import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers/providers.dart';
import '../../core/services/link_service.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import 'scanner_screen.dart';

/// Connection Manager (spec §5.6, §6.7–6.10, §11.5–11.10, Pro §7):
/// the computer hosts the link and shows a QR code; the phone scans it and
/// connects over the local network (Wi-Fi / LAN / Hotspot / Wi-Fi Direct /
/// USB or Bluetooth tethering). Status: Connected / Connecting / Disconnected.
class ConnectionScreen extends ConsumerStatefulWidget {
  const ConnectionScreen({super.key});
  @override
  ConsumerState<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends ConsumerState<ConnectionScreen> {
  bool _discovering = false;
  List<DiscoveredHost> _found = const [];
  bool _busy = false;

  bool get _isPc => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final link = ref.read(linkProvider);
      if (link.hosting) link.refreshAddresses();
      if (!_isPc && link.role == LinkRole.none) _discover();
    });
  }

  Future<void> _startHost() async {
    final link = ref.read(linkProvider);
    final s = ref.read(settingsProvider);
    setState(() => _busy = true);
    try {
      await link.startHost(port: s.linkServerPort, code: s.linkHostCode ?? LinkService.newCode());
      if (link.addresses.isEmpty && mounted) {
        showToast(context, context.tr('شبکه‌ای پیدا نشد. به Wi-Fi یا LAN وصل شوید.', 'No network found. Connect to Wi-Fi or LAN.'),
            kind: ToastKind.warning);
      }
    } catch (e) {
      if (mounted) {
        showToast(context, context.tr('راه‌اندازی اتصال ممکن نشد (پورت ${s.linkServerPort}).', 'Could not start the link (port ${s.linkServerPort}).'),
            kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newCode() async {
    final ok = await confirmDialog(context,
        title: context.tr('کد اتصال جدید', 'New pairing code'),
        message: context.tr('گوشی‌های قبلی باید دوباره QR را اسکن کنند. ادامه می‌دهید؟', 'Previously paired phones must scan the QR again. Continue?'));
    if (!ok) return;
    final code = LinkService.newCode();
    ref.read(settingsProvider.notifier).update({'linkHostCode': code});
    final link = ref.read(linkProvider);
    if (link.hosting) await link.startHost(port: ref.read(settingsProvider).linkServerPort, code: code);
  }

  Future<void> _discover() async {
    setState(() => _discovering = true);
    final r = await LinkService.discover();
    if (!mounted) return;
    setState(() {
      _found = r;
      _discovering = false;
    });
  }

  Future<void> _connect(LinkPairing p) async {
    setState(() => _busy = true);
    final link = ref.read(linkProvider);
    final ok = await link.connect(p);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.read(settingsProvider.notifier).update({
        'linkLastHost': p.host,
        'linkLastPort': p.port,
        'linkLastToken': p.code,
        'linkLastName': link.hostName ?? p.name,
        'linkLastDeviceId': p.deviceId,
      });
      Haptics.success();
      showToast(context, '${context.tr('متصل شد به', 'Connected to')} ${link.hostName ?? p.name} ✓');
    } else {
      showToast(
        context,
        link.lastError == 'denied'
            ? context.tr('کد اتصال نادرست است. QR را دوباره اسکن کنید.', 'Wrong pairing code. Scan the QR again.')
            : context.tr('اتصال برقرار نشد. هر دو دستگاه باید در یک شبکه باشند.', 'Could not connect. Both devices must be on the same network.'),
        kind: ToastKind.error,
      );
    }
  }

  Future<void> _scanQr() async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScannerScreen(mode: ScanMode.pick)),
    );
    if (raw == null || !mounted) return;
    final p = LinkPairing.parse(raw);
    if (p == null) {
      showToast(context, context.tr('این QR مربوط به میرزا شاپ نیست.', 'This QR is not a Mirza Shop code.'), kind: ToastKind.error);
      return;
    }
    await _connect(p);
  }

  Future<void> _manual({DiscoveredHost? host}) async {
    final hostC = TextEditingController(text: host?.host ?? ref.read(settingsProvider).linkLastHost ?? '');
    final portC = TextEditingController(text: '${host?.port ?? ref.read(settingsProvider).linkServerPort}');
    final codeC = TextEditingController();
    final r = await showDialog<LinkPairing>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(host == null ? ctx.tr('اتصال دستی', 'Manual connection') : host.name),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (host == null) ...[
              TextField(
                controller: hostC,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: ctx.tr('آدرس IP کامپیوتر', 'Computer IP address'), hintText: '192.168.1.10'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: portC,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: ctx.tr('پورت', 'Port')),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: codeC,
              autofocus: true,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              maxLength: 6,
              decoration: InputDecoration(labelText: ctx.tr('کد اتصال ۶ رقمی', '6-digit pairing code')),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final port = int.tryParse(portC.text.trim());
              final code = Fmt.toLatinDigits(codeC.text.trim());
              if (hostC.text.trim().isEmpty || port == null || code.length < 4) return;
              Navigator.pop(
                ctx,
                LinkPairing(host: hostC.text.trim(), port: port, code: code, name: host?.name ?? hostC.text.trim(), deviceId: host?.deviceId ?? ''),
              );
            },
            child: Text(ctx.tr('اتصال', 'Connect')),
          ),
        ],
      ),
    );
    if (r != null) await _connect(r);
  }

  @override
  Widget build(BuildContext context) {
    final link = ref.watch(linkProvider);
    final s = ref.watch(settingsProvider);
    final mz = context.mz;
    final wide = MediaQuery.sizeOf(context).width > 900;

    final statusColor = switch (link.status) {
      LinkStatus.connected => mz.success,
      LinkStatus.connecting => mz.warning,
      LinkStatus.disconnected => mz.error,
    };
    final statusText = switch (link.status) {
      LinkStatus.connected => context.tr('متصل', 'Connected'),
      LinkStatus.connecting => context.tr('در حال اتصال', 'Connecting'),
      LinkStatus.disconnected => context.tr('قطع', 'Disconnected'),
    };

    final statusCard = GlassCard(
      neonBorder: link.status == LinkStatus.connected,
      child: Row(children: [
        NeonPulse(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(shape: BoxShape.circle, color: statusColor, boxShadow: [BoxShadow(color: statusColor, blurRadius: 12)]),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(statusText, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: statusColor)),
            Text(
              switch (link.role) {
                LinkRole.host => '${context.tr('این دستگاه میزبان است', 'This device is the host')} • ${Fmt.number(link.peers.length)} ${context.tr('دستگاه متصل', 'connected')}',
                LinkRole.client => '${context.tr('متصل به', 'Connected to')}: ${link.hostName ?? link.target?.name ?? ''}'
                    '${link.pendingCount > 0 ? ' • ${Fmt.number(link.pendingCount)} ${context.tr('اسکن در صف ارسال', 'scans queued')}' : ''}',
                LinkRole.none => context.tr('اتصالی برقرار نیست', 'No connection'),
              },
              style: context.tt.bodySmall,
            ),
          ]),
        ),
        if (link.role == LinkRole.client) ...[
          if (link.status != LinkStatus.connected)
            TextButton(onPressed: () => link.reconnect(), child: Text(context.tr('اتصال مجدد', 'Reconnect'))),
          TextButton(onPressed: () => link.disconnect(), child: Text(context.tr('قطع اتصال', 'Disconnect'), style: TextStyle(color: mz.error))),
        ],
      ]),
    );

    // ---------------------------------------------------------------- host --
    final pairing = link.pairing;
    final hostCard = GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.computer_rounded, color: mz.neon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_isPc ? context.tr('اتصال گوشی به این کامپیوتر', 'Connect a phone to this computer') : context.tr('میزبان شدن این دستگاه', 'Host on this device'),
                style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          if (link.hosting)
            IconButton(tooltip: context.tr('کد جدید', 'New code'), onPressed: _newCode, icon: const Icon(Icons.refresh_rounded)),
        ]),
        const SizedBox(height: 12),
        if (!link.hosting)
          FilledButton.icon(
            onPressed: _busy ? null : _startHost,
            icon: const Icon(Icons.wifi_tethering_rounded),
            label: Text(context.tr('شروع اتصال و نمایش QR', 'Start link & show QR')),
          )
        else ...[
          if (pairing == null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(context.tr('هیچ شبکه‌ای پیدا نشد. به Wi-Fi، LAN یا هات‌اسپات وصل شوید.', 'No network found. Connect to Wi-Fi, LAN or a hotspot.'),
                  textAlign: TextAlign.center),
            )
          else
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: mz.glowShadow(1)),
                child: QrImageView(data: pairing.toUri(), size: 230, backgroundColor: Colors.white),
              ),
            ),
          const SizedBox(height: 14),
          Center(
            child: SelectableText(
              '${context.tr('کد اتصال', 'Pairing code')}: ${link.code}',
              style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2, color: mz.neon),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              '${link.addresses.join('  •  ')}   ${context.tr('پورت', 'port')} ${link.port}',
              textDirection: TextDirection.ltr,
              style: context.tt.bodySmall,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('در گوشی: منو ← اتصال گوشی و کامپیوتر ← اسکن QR', 'On the phone: Menu → Phone ↔ PC connection → Scan QR'),
            textAlign: TextAlign.center,
            style: context.tt.bodySmall,
          ),
          if (link.peers.isNotEmpty) ...[
            const Divider(height: 24),
            for (final p in link.peers)
              ListTile(
                leading: Icon(Icons.smartphone_rounded, color: mz.success),
                title: Text(p.name),
                subtitle: Text('${p.address} • ${Fmt.date(p.connectedAt, withTime: true)}', textDirection: TextDirection.ltr),
                trailing: IconButton(
                  tooltip: context.tr('قطع', 'Disconnect'),
                  icon: Icon(Icons.link_off_rounded, color: mz.error),
                  onPressed: () => link.disconnectPeer(p),
                ),
              ),
          ],
          const SizedBox(height: 8),
          if (link.peers.isNotEmpty)
            _SyncButton(
            busy: false,
            lastSyncAt: link.lastSyncAt,
            label: context.tr('انتقال و همگام‌سازی کالاها با گوشی', 'Transfer & sync products with the phone'),
            onPressed: () {
              link.requestSyncFromPhones();
              showToast(context, context.tr('درخواست همگام‌سازی به گوشی ارسال شد…', 'Sync request sent to the phone…'),
                  kind: ToastKind.info);
            },
          ),
          if (link.peers.isNotEmpty) const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => link.stopHost(),
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(context.tr('توقف اتصال', 'Stop link')),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: s.linkHostOnStart,
          onChanged: (v) => ref.read(settingsProvider.notifier).update({'linkHostOnStart': v}),
          title: Text(context.tr('شروع خودکار هنگام باز شدن برنامه', 'Start automatically when the app opens')),
        ),
      ]),
    );

    // -------------------------------------------------------------- client --
    final clientCard = GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.smartphone_rounded, color: mz.neon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(context.tr('اتصال به کامپیوتر', 'Connect to a computer'), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 12),
        if (link.role == LinkRole.client && link.status == LinkStatus.connected) ...[
          SizedBox(
            height: 64,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScannerScreen(mode: ScanMode.remote))),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 28),
              label: Text(context.tr('اسکن و ارسال به کامپیوتر', 'Scan & send to computer'), style: const TextStyle(fontSize: 17)),
            ),
          ),
          const SizedBox(height: 8),
          _SyncButton(
            busy: link.syncing,
            lastSyncAt: link.lastSyncAt,
            label: context.tr('انتقال و همگام‌سازی کالاها با کامپیوتر', 'Transfer & sync products with the computer'),
            onPressed: () => link.syncNow(),
          ),
          const SizedBox(height: 8),
        ],
        if (cameraScanSupported)
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _scanQr,
            icon: const Icon(Icons.qr_code_2_rounded),
            label: Text(context.tr('اسکن QR کامپیوتر', "Scan the computer's QR")),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _manual(),
          icon: const Icon(Icons.edit_rounded),
          label: Text(context.tr('اتصال دستی (IP و کد)', 'Manual connection (IP & code)')),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text(context.tr('دستگاه‌های پیدا شده در شبکه', 'Devices found on the network'), style: context.tt.labelLarge)),
          if (_discovering)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          else
            IconButton(tooltip: context.tr('جستجو', 'Search'), onPressed: _discover, icon: const Icon(Icons.radar_rounded)),
        ]),
        if (_found.isEmpty && !_discovering)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(context.tr('دستگاهی پیدا نشد.', 'No devices found.'), style: context.tt.bodySmall),
          ),
        for (final h in _found)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.computer_rounded, color: mz.neon),
            title: Text(h.name),
            subtitle: Text('${h.host}:${h.port}', textDirection: TextDirection.ltr),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _manual(host: h),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: s.linkAutoConnect,
          onChanged: (v) => ref.read(settingsProvider.notifier).update({'linkAutoConnect': v}),
          title: Text(context.tr('اتصال خودکار به آخرین دستگاه', 'Auto-connect to the last device')),
        ),
      ]),
    );

    // ---------------------------------------------------------- transports --
    String tName(LinkTransport t) => switch (t) {
          LinkTransport.wifi => 'Wi-Fi',
          LinkTransport.lan => 'LAN',
          LinkTransport.wifiDirect => 'Wi-Fi Direct',
          LinkTransport.hotspot => context.tr('هات‌اسپات', 'Hotspot'),
          LinkTransport.usb => 'USB',
          LinkTransport.bluetooth => context.tr('بلوتوث', 'Bluetooth'),
        };
    String tHelp(LinkTransport t) => switch (t) {
          LinkTransport.wifi => context.tr('هر دو دستگاه به یک مودم Wi-Fi وصل باشند.', 'Both devices on the same Wi-Fi router.'),
          LinkTransport.lan => context.tr('کامپیوتر با کابل و گوشی با Wi-Fi به همان مودم وصل باشند.', 'PC by cable and phone by Wi-Fi on the same router.'),
          LinkTransport.wifiDirect => context.tr('گوشی و کامپیوتر را با Wi-Fi Direct جفت کنید، سپس QR را اسکن کنید.', 'Pair phone and PC with Wi-Fi Direct, then scan the QR.'),
          LinkTransport.hotspot => context.tr('هات‌اسپات گوشی را روشن کنید و کامپیوتر را به آن وصل کنید (بدون اینترنت هم کار می‌کند).',
              "Turn on the phone's hotspot and connect the PC to it (works without internet)."),
          LinkTransport.usb => context.tr('گوشی را با کابل USB وصل کنید و «USB Tethering» را روشن کنید.', 'Connect the phone by USB cable and enable «USB tethering».'),
          LinkTransport.bluetooth => context.tr('گوشی و کامپیوتر را جفت کنید و «Bluetooth Tethering / PAN» را روشن کنید.', 'Pair phone and PC and enable «Bluetooth tethering / PAN».'),
        };
    final transportCard = GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(context.tr('نوع اتصال', 'Connection type'), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in LinkTransport.values)
            ChoiceChip(
              label: Text(tName(t)),
              selected: s.linkTransport == t,
              onSelected: (_) => ref.read(settingsProvider.notifier).update({'linkTransport': t.name}),
            ),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 18, color: mz.neon),
          const SizedBox(width: 8),
          Expanded(child: Text(tHelp(s.linkTransport), style: context.tt.bodySmall?.copyWith(height: 1.6))),
        ]),
        const SizedBox(height: 6),
        Text(
          context.tr('اتصال کاملاً محلی و رمزدار با کد است و به اینترنت نیاز ندارد. پورت: ${s.linkServerPort}',
              'The link is fully local, protected by the pairing code, and needs no internet. Port: ${s.linkServerPort}'),
          style: context.tt.bodySmall,
        ),
        if (link.lastError != null && link.status == LinkStatus.disconnected) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: () => Clipboard.setData(ClipboardData(text: link.lastError!)),
            child: Text('${context.tr('آخرین خطا', 'Last error')}: ${link.lastError}',
                maxLines: 2, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: mz.error)),
          ),
        ],
      ]),
    );

    final children = _isPc
        ? [statusCard, const SizedBox(height: 12), hostCard, const SizedBox(height: 12), transportCard, const SizedBox(height: 12), clientCard]
        : [statusCard, const SizedBox(height: 12), clientCard, const SizedBox(height: 12), transportCard, const SizedBox(height: 12), hostCard];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('مدیریت اتصال', 'Connection manager'))),
      body: AppBackground(
        child: wide
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  statusCard,
                  const SizedBox(height: 14),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _isPc ? hostCard : clientCard),
                    const SizedBox(width: 14),
                    Expanded(child: Column(children: [transportCard, const SizedBox(height: 14), _isPc ? clientCard : hostCard])),
                  ]),
                ]),
              )
            : ListView(padding: const EdgeInsets.all(16), children: [FadeSlideIn(child: Column(children: children))]),
      ),
    );
  }
}


/// «Transfer & sync products» (phone ↔ computer, both directions).
class _SyncButton extends StatelessWidget {
  final bool busy;
  final DateTime? lastSyncAt;
  final String label;
  final VoidCallback onPressed;
  const _SyncButton({required this.busy, required this.lastSyncAt, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.tonalIcon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.sync_rounded),
        label: Text(busy ? context.tr('در حال همگام‌سازی…', 'Syncing…') : label, maxLines: 2, textAlign: TextAlign.center),
      ),
      const SizedBox(height: 4),
      Text(
        lastSyncAt == null
            ? context.tr('کالاهای هر دو دستگاه با هم یکی می‌شوند؛ چیزی حذف نمی‌شود.',
                'Products of both devices are merged; nothing is deleted.')
            : '${context.tr('آخرین همگام‌سازی', 'Last sync')}: ${Fmt.digits(TimeOfDay.fromDateTime(lastSyncAt!).format(context))}',
        textAlign: TextAlign.center,
        style: context.tt.bodySmall,
      ),
    ]);
  }
}
