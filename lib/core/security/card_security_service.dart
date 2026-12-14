import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class CardSecurityService {
  static const _privacyChannel = MethodChannel('com.wiremit.app/privacy');
  final LocalAuthentication _auth;

  CardSecurityService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  /// Prompts device biometrics (Face ID / Fingerprint / Device PIN fallback).
  Future<bool> authenticateToRevealCard() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck && !isSupported) return false;

      return await _auth.authenticate(
        localizedReason: 'Authenticate to view your Wiremit card details',
        options: const AuthenticationOptions(
          biometricOnly: false, // Allows device PIN/passcode if biometrics fail
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }

  /// Toggles OS-level screenshot & app-switcher preview blocking (Android FLAG_SECURE).
  Future<void> setScreenSecurityEnabled(bool enabled) async {
    try {
      await _privacyChannel.invokeMethod<void>('setSecureFlag', {
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Safe no-op if native channel isn't wired yet or on platforms without FLAG_SECURE
    }
  }
}
