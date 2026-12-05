import 'dart:io';

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'crypto_service.dart';
import 'logging_service.dart';

/// App lock & manager password (spec §7.6, §12.12, §13.7, §27.5, Pro §11).
class SecurityService {
  final LocalAuthentication _auth = LocalAuthentication();

  /// Returns (hash, salt) for a new secret.
  (String, String) createSecret(String secret) {
    final salt = CryptoService.randomSalt();
    return (CryptoService.hashSecret(secret, salt), salt);
  }

  bool verify(String secret, String? hash, String? salt) {
    if (hash == null || salt == null) return false;
    return CryptoService.verifySecret(secret, salt, hash);
  }

  /// Whether fingerprint / face / Windows Hello is available on this device.
  Future<bool> biometricAvailable() async {
    try {
      if (!(Platform.isAndroid || Platform.isWindows || Platform.isIOS)) return false;
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      if (Platform.isWindows) return true;
      final can = await _auth.canCheckBiometrics;
      final list = await _auth.getAvailableBiometrics();
      return can && list.isNotEmpty;
    } catch (e) {
      LoggingService.instance.warn('security', 'biometric check failed: $e');
      return false;
    }
  }

  Future<bool> authenticateBiometric(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
    } on PlatformException catch (e) {
      LoggingService.instance.warn('security', 'biometric failed: ${e.code}');
      return false;
    } catch (e) {
      LoggingService.instance.warn('security', 'biometric failed: $e');
      return false;
    }
  }
}
