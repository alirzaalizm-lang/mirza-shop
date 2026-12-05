import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../config/app_info.dart';
import 'logging_service.dart';

/// Connection status shown in the Connection Manager (Pro §7).
enum LinkStatus { disconnected, connecting, connected }

/// This device's role: the computer usually *hosts*, the phone is the client
/// (wireless barcode scanner – spec §6.7, §11.5).
enum LinkRole { none, host, client }

/// Pairing information encoded in the QR "connection code".
class LinkPairing {
  final String host;
  final int port;
  final String code;
  final String name;
  final String deviceId;
  const LinkPairing({
    required this.host,
    required this.port,
    required this.code,
    required this.name,
    required this.deviceId,
  });

  /// mirzashop://link?h=192.168.1.5&p=47800&c=123456&n=PC&d=abcd&v=1
  String toUri() => Uri(scheme: 'mirzashop', host: 'link', queryParameters: {
        'h': host,
        'p': '$port',
        'c': code,
        'n': name,
        'd': deviceId,
        'v': '${AppInfo.linkProtocolVersion}',
      }).toString();

  static LinkPairing? parse(String raw) {
    try {
      final u = Uri.parse(raw.trim());
      if (u.scheme != 'mirzashop' || u.host != 'link') return null;
      final q = u.queryParameters;
      final host = q['h'];
      final port = int.tryParse(q['p'] ?? '');
      final code = q['c'];
      if (host == null || port == null || code == null) return null;
      return LinkPairing(host: host, port: port, code: code, name: q['n'] ?? host, deviceId: q['d'] ?? '');
    } catch (_) {
      return null;
    }
  }
}

/// A phone connected to this host.
class LinkPeer {
  final String id;
  final String name;
  final String platform;
  final String address;
  final DateTime connectedAt;
  int scans = 0;
  LinkPeer(this.id, this.name, this.platform, this.address, this.connectedAt);
}

/// Something that happened on the link (consumed by the UI).
sealed class LinkEvent {
  const LinkEvent();
}

/// Host side: a phone sent a scanned barcode.
class LinkScanEvent extends LinkEvent {
  final String code;
  final LinkPeer peer;
  const LinkScanEvent(this.code, this.peer);
}

/// Client side: the host answered a scan.
class LinkResultEvent extends LinkEvent {
  final String code;
  final Map<String, Object?>? product;
  const LinkResultEvent(this.code, this.product);
}

/// Client side: the connection was lost unexpectedly (spec §6.10, §11.10).
class LinkLostEvent extends LinkEvent {
  const LinkLostEvent();
}

class LinkDeniedEvent extends LinkEvent {
  const LinkDeniedEvent();
}

class LinkPeersChangedEvent extends LinkEvent {
  const LinkPeersChangedEvent();
}

/// A host found with LAN discovery.
class DiscoveredHost {
  final String host;
  final int port;
  final String name;
  final String deviceId;
  const DiscoveredHost(this.host, this.port, this.name, this.deviceId);
}

/// Offline phone <-> computer link over the local network (WebSocket) with
/// UDP discovery (spec §2.14, §5.6, §6.7–6.10, §11.5–11.10, Pro §7).
/// Wi-Fi, LAN, hotspot, Wi-Fi Direct and USB/Bluetooth tethering all provide
/// an IP network, so the same protocol works for every transport.
class LinkService extends ChangeNotifier {
  LinkService({required this.deviceId, required this.deviceName});

  final String deviceId;
  String deviceName;

  /// Host side lookup: barcode -> product json (or null when not found).
  Future<Map<String, Object?>?> Function(String code)? lookup;

  final _events = StreamController<LinkEvent>.broadcast();
  Stream<LinkEvent> get events => _events.stream;

  LinkRole _role = LinkRole.none;
  LinkRole get role => _role;

  LinkStatus _status = LinkStatus.disconnected;
  LinkStatus get status => _status;

  String? _error;
  String? get lastError => _error;

  // ------------------------------------------------------------------ host --
  HttpServer? _server;
  RawDatagramSocket? _discovery;
  final Map<WebSocket, LinkPeer> _clients = {};
  String _code = '';
  int _port = AppInfo.linkDefaultPort;
  List<String> _addresses = const [];

  bool get hosting => _server != null;
  String get code => _code;
  int get port => _port;
  List<String> get addresses => _addresses;
  List<LinkPeer> get peers => _clients.values.toList();

  static String newCode() => (100000 + Random.secure().nextInt(900000)).toString();

  LinkPairing? get pairing => _addresses.isEmpty
      ? null
      : LinkPairing(host: _addresses.first, port: _port, code: _code, name: deviceName, deviceId: deviceId);

  /// Starts accepting phones. [code] keeps the pairing stable across restarts
  /// so automatic re-connection works.
  Future<void> startHost({required int port, required String code}) async {
    await stopHost();
    _code = code;
    _error = null;
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port, shared: true);
    } on SocketException catch (e) {
      // Port busy – fall back to an ephemeral port.
      LoggingService.instance.warn('link', 'port $port busy: ${e.message}');
      _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _port = _server!.port;
    _role = LinkRole.host;
    _addresses = await localAddresses();
    _server!.listen(_onHttp, onError: (Object e) => LoggingService.instance.warn('link', 'server: $e'));
    await _startDiscoveryResponder();
    _status = LinkStatus.connecting; // waiting for phones
    LoggingService.instance.info('link', 'hosting on $_addresses:$_port');
    notifyListeners();
  }

  Future<void> refreshAddresses() async {
    _addresses = await localAddresses();
    notifyListeners();
  }

  Future<void> _startDiscoveryResponder() async {
    try {
      _discovery = await RawDatagramSocket.bind(InternetAddress.anyIPv4, AppInfo.linkDiscoveryPort, reuseAddress: true);
      _discovery!.listen((ev) {
        if (ev != RawSocketEvent.read) return;
        final d = _discovery?.receive();
        if (d == null) return;
        final msg = utf8.decode(d.data, allowMalformed: true);
        if (msg.startsWith('MIRZASHOP?')) {
          final reply = utf8.encode(jsonEncode({
            'app': 'mirzashop',
            'id': deviceId,
            'name': deviceName,
            'port': _port,
            'v': AppInfo.linkProtocolVersion,
          }));
          _discovery?.send(reply, d.address, d.port);
        }
      });
    } catch (e) {
      LoggingService.instance.warn('link', 'discovery responder unavailable: $e');
    }
  }

  Future<void> _onHttp(HttpRequest req) async {
    if (req.uri.path == '/ping') {
      req.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'app': 'mirzashop', 'id': deviceId, 'name': deviceName}))
        ..close();
      return;
    }
    if (req.uri.path != '/link' || !WebSocketTransformer.isUpgradeRequest(req)) {
      req.response
        ..statusCode = HttpStatus.notFound
        ..close();
      return;
    }
    final ws = await WebSocketTransformer.upgrade(req);
    ws.pingInterval = const Duration(seconds: 4);
    final address = req.connectionInfo?.remoteAddress.address ?? '?';
    var authed = false;
    ws.listen((data) async {
      Map<String, Object?> m;
      try {
        m = (jsonDecode(data as String) as Map).cast<String, Object?>();
      } catch (_) {
        return;
      }
      final type = m['type'];
      if (!authed) {
        if (type == 'hello' && m['code'] == _code) {
          authed = true;
          final peer = LinkPeer(
            (m['id'] as String?) ?? address,
            (m['name'] as String?) ?? address,
            (m['platform'] as String?) ?? '',
            address,
            DateTime.now(),
          );
          _clients[ws] = peer;
          ws.add(jsonEncode({'type': 'welcome', 'name': deviceName, 'id': deviceId}));
          _status = LinkStatus.connected;
          _events.add(const LinkPeersChangedEvent());
          notifyListeners();
        } else {
          ws.add(jsonEncode({'type': 'denied'}));
          await ws.close(4001, 'denied');
        }
        return;
      }
      final peer = _clients[ws];
      if (peer == null) return;
      switch (type) {
        case 'scan':
          final code = (m['code'] as String?)?.trim() ?? '';
          if (code.isEmpty) return;
          peer.scans++;
          _events.add(LinkScanEvent(code, peer));
          Map<String, Object?>? product;
          try {
            product = await lookup?.call(code);
          } catch (e) {
            LoggingService.instance.warn('link', 'lookup failed: $e');
          }
          ws.add(jsonEncode({'type': 'result', 'code': code, 'seq': m['seq'], 'product': product}));
        case 'ping':
          ws.add(jsonEncode({'type': 'pong'}));
      }
    }, onDone: () {
      _clients.remove(ws);
      if (_role == LinkRole.host) {
        _status = _clients.isEmpty ? LinkStatus.connecting : LinkStatus.connected;
        _events.add(const LinkPeersChangedEvent());
        notifyListeners();
      }
    }, onError: (Object _) {});
  }

  void disconnectPeer(LinkPeer peer) {
    final ws = _clients.entries.where((e) => e.value == peer).map((e) => e.key).firstOrNull;
    ws?.close(4000, 'bye');
  }

  Future<void> stopHost() async {
    for (final ws in _clients.keys.toList()) {
      await ws.close(4000, 'host stopped');
    }
    _clients.clear();
    await _server?.close(force: true);
    _server = null;
    _discovery?.close();
    _discovery = null;
    if (_role == LinkRole.host) {
      _role = LinkRole.none;
      _status = LinkStatus.disconnected;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- client --
  WebSocket? _socket;
  LinkPairing? _target;
  LinkPairing? get target => _target;
  String? _hostName;
  String? get hostName => _hostName;
  bool _userClosed = false;
  Timer? _reconnectTimer;
  int _attempt = 0;
  int _seq = 0;

  /// Scans that could not be sent yet – they are re-sent after reconnecting
  /// so no information is lost (spec §6.10).
  final List<String> _pending = [];
  int get pendingCount => _pending.length;

  /// Connects to a host. Returns true when the host accepted the code.
  Future<bool> connect(LinkPairing pairing) async {
    if (_role == LinkRole.host) await stopHost();
    _reconnectTimer?.cancel();
    _target = pairing;
    _userClosed = false;
    _role = LinkRole.client;
    _status = LinkStatus.connecting;
    _error = null;
    notifyListeners();
    try {
      final ws = await WebSocket.connect('ws://${pairing.host}:${pairing.port}/link')
          .timeout(const Duration(seconds: 6));
      ws.pingInterval = const Duration(seconds: 4);
      final welcome = Completer<bool>();
      ws.add(jsonEncode({
        'type': 'hello',
        'code': pairing.code,
        'id': deviceId,
        'name': deviceName,
        'platform': Platform.operatingSystem,
        'v': AppInfo.linkProtocolVersion,
      }));
      ws.listen((data) {
        Map<String, Object?> m;
        try {
          m = (jsonDecode(data as String) as Map).cast<String, Object?>();
        } catch (_) {
          return;
        }
        switch (m['type']) {
          case 'welcome':
            _hostName = m['name'] as String?;
            if (!welcome.isCompleted) welcome.complete(true);
          case 'denied':
            if (!welcome.isCompleted) welcome.complete(false);
          case 'result':
            final prod = m['product'];
            _events.add(LinkResultEvent(
                (m['code'] as String?) ?? '', prod is Map ? prod.cast<String, Object?>() : null));
        }
      }, onDone: () {
        if (!welcome.isCompleted) welcome.complete(false);
        _onClientClosed(ws);
      }, onError: (Object _) {});
      final ok = await welcome.future.timeout(const Duration(seconds: 6), onTimeout: () => false);
      if (!ok) {
        _userClosed = true;
        await ws.close();
        _socket = null;
        _status = LinkStatus.disconnected;
        _role = LinkRole.none;
        _error = 'denied';
        _events.add(const LinkDeniedEvent());
        notifyListeners();
        return false;
      }
      _socket = ws;
      _attempt = 0;
      _status = LinkStatus.connected;
      notifyListeners();
      _flushPending();
      return true;
    } catch (e) {
      _socket = null;
      _status = LinkStatus.disconnected;
      _error = e is TimeoutException ? 'timeout' : e.toString();
      LoggingService.instance.warn('link', 'connect failed: $e');
      notifyListeners();
      return false;
    }
  }

  void _onClientClosed(WebSocket ws) {
    if (_socket != ws) return;
    _socket = null;
    if (_userClosed) return;
    _status = LinkStatus.disconnected;
    _events.add(const LinkLostEvent());
    notifyListeners();
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    if (_userClosed || _target == null) return;
    _attempt++;
    final delay = Duration(seconds: min(30, 2 * _attempt));
    _reconnectTimer = Timer(delay, () async {
      if (_userClosed || _target == null || _status == LinkStatus.connected) return;
      final ok = await reconnect();
      if (!ok) _scheduleReconnect();
    });
  }

  /// Tries the saved host; if it moved to another IP, finds it with discovery.
  Future<bool> reconnect() async {
    final t = _target;
    if (t == null) return false;
    if (await connect(t)) return true;
    if (t.deviceId.isNotEmpty) {
      final found = await discover();
      for (final h in found) {
        if (h.deviceId == t.deviceId) {
          return connect(LinkPairing(host: h.host, port: h.port, code: t.code, name: h.name, deviceId: h.deviceId));
        }
      }
    }
    return false;
  }

  /// Phone side: send a scanned barcode to the computer.
  void sendScan(String code) {
    final ws = _socket;
    if (ws == null || _status != LinkStatus.connected) {
      _pending.add(code);
      notifyListeners();
      return;
    }
    ws.add(jsonEncode({'type': 'scan', 'code': code, 'seq': ++_seq}));
  }

  void _flushPending() {
    if (_pending.isEmpty) return;
    final items = List<String>.from(_pending);
    _pending.clear();
    for (final c in items) {
      sendScan(c);
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    _userClosed = true;
    _reconnectTimer?.cancel();
    final ws = _socket;
    _socket = null;
    await ws?.close(4000, 'bye');
    if (_role == LinkRole.client) _role = LinkRole.none;
    _status = LinkStatus.disconnected;
    notifyListeners();
  }

  // ------------------------------------------------------------- discovery --
  /// Broadcasts on the LAN and returns Mirza Shop hosts that answered.
  static Future<List<DiscoveredHost>> discover({Duration wait = const Duration(milliseconds: 1800)}) async {
    final out = <String, DiscoveredHost>{};
    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      sock.broadcastEnabled = true;
      sock.listen((ev) {
        if (ev != RawSocketEvent.read) return;
        final d = sock?.receive();
        if (d == null) return;
        try {
          final m = (jsonDecode(utf8.decode(d.data)) as Map).cast<String, Object?>();
          if (m['app'] != 'mirzashop') return;
          final id = (m['id'] as String?) ?? d.address.address;
          out[id] = DiscoveredHost(d.address.address, (m['port'] as num).toInt(), (m['name'] as String?) ?? '', id);
        } catch (_) {}
      });
      final probe = utf8.encode('MIRZASHOP?');
      final targets = <InternetAddress>{InternetAddress('255.255.255.255')};
      for (final a in await localAddresses()) {
        final parts = a.split('.');
        if (parts.length == 4) targets.add(InternetAddress('${parts[0]}.${parts[1]}.${parts[2]}.255'));
      }
      for (var i = 0; i < 3; i++) {
        for (final t in targets) {
          try {
            sock.send(probe, t, AppInfo.linkDiscoveryPort);
          } catch (_) {}
        }
        await Future<void>.delayed(Duration(milliseconds: wait.inMilliseconds ~/ 3));
      }
    } catch (e) {
      LoggingService.instance.warn('link', 'discovery failed: $e');
    } finally {
      sock?.close();
    }
    return out.values.toList();
  }

  /// IPv4 addresses of this device, private-network addresses first.
  static Future<List<String>> localAddresses() async {
    try {
      final list = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
      final all = <String>[
        for (final i in list)
          for (final a in i.addresses)
            if (!a.isLoopback && !a.address.startsWith('169.254.')) a.address
      ];
      int rank(String a) {
        if (a.startsWith('192.168.')) return 0;
        if (a.startsWith('10.')) return 1;
        if (RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a)) return 2;
        return 3;
      }

      all.sort((a, b) => rank(a).compareTo(rank(b)));
      return all;
    } catch (_) {
      return const [];
    }
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    stopHost();
    disconnect();
    _events.close();
    super.dispose();
  }
}
