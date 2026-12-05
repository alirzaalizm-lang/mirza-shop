import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

/// Password hashing & optional encryption of sensitive files
/// (spec §7.6, §13.7, §27.7, Pro §11).
class CryptoService {
  CryptoService._();

  static final Random _rng = Random.secure();

  static String randomSalt([int length = 16]) =>
      base64Url.encode(List<int>.generate(length, (_) => _rng.nextInt(256)));

  static Uint8List randomBytes(int length) =>
      Uint8List.fromList(List<int>.generate(length, (_) => _rng.nextInt(256)));

  /// Iterated, salted SHA-256 – used for the app lock PIN/password and the
  /// manager password. Never stores the secret itself.
  static String hashSecret(String secret, String salt, {int rounds = 12000}) {
    var bytes = utf8.encode('$salt::$secret');
    var digest = crypto.sha256.convert(bytes).bytes;
    for (var i = 0; i < rounds; i++) {
      digest = crypto.sha256.convert([...digest, ...bytes]).bytes;
    }
    return base64.encode(digest);
  }

  static bool verifySecret(String secret, String salt, String expectedHash) {
    final h = hashSecret(secret, salt);
    // constant-time compare
    if (h.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < h.length; i++) {
      diff |= h.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  // ---------------------------------------------------------------------------
  // AES-256-GCM file encryption (backups)
  // ---------------------------------------------------------------------------

  static const List<int> magic = [0x4D, 0x53, 0x42, 0x4B, 0x31]; // "MSBK1"

  static bool isEncrypted(List<int> bytes) {
    if (bytes.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  static Future<SecretKey> _deriveKey(String password, List<int> salt) {
    final pbkdf2 = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 20000, bits: 256);
    return pbkdf2.deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
  }

  /// Layout: magic(5) | salt(16) | nonce(12) | mac(16) | ciphertext
  static Future<Uint8List> encrypt(List<int> plain, String password) async {
    final salt = randomBytes(16);
    final nonce = randomBytes(12);
    final key = await _deriveKey(password, salt);
    final box = await AesGcm.with256bits().encrypt(plain, secretKey: key, nonce: nonce);
    final out = BytesBuilder(copy: false)
      ..add(magic)
      ..add(salt)
      ..add(nonce)
      ..add(box.mac.bytes)
      ..add(box.cipherText);
    return out.toBytes();
  }

  /// Throws [SecretBoxAuthenticationError] when the password is wrong.
  static Future<Uint8List> decrypt(List<int> data, String password) async {
    if (!isEncrypted(data) || data.length < 5 + 16 + 12 + 16) {
      throw const FormatException('not-encrypted');
    }
    var o = magic.length;
    final salt = data.sublist(o, o + 16);
    o += 16;
    final nonce = data.sublist(o, o + 12);
    o += 12;
    final mac = data.sublist(o, o + 16);
    o += 16;
    final cipher = data.sublist(o);
    final key = await _deriveKey(password, salt);
    final plain = await AesGcm.with256bits().decrypt(SecretBox(cipher, nonce: nonce, mac: Mac(mac)), secretKey: key);
    return Uint8List.fromList(plain);
  }
}
