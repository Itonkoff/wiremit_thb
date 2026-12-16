import 'package:flutter/foundation.dart';

class PlatformInfo {
  final bool isAndroid;
  final bool isIOS;
  final bool isWeb;

  const PlatformInfo._({
    this.isAndroid = false,
    this.isIOS = false,
    this.isWeb = false,
  });

  static PlatformInfo get current =>
      switch (kIsWeb ? null : defaultTargetPlatform) {
        TargetPlatform.android => const PlatformInfo._(isAndroid: true),
        TargetPlatform.iOS => const PlatformInfo._(isIOS: true),
        null => const PlatformInfo._(isWeb: true),
        _ => const PlatformInfo._(),
      };

  String? get walletName => isIOS
      ? 'Apple Wallet'
      : isAndroid
      ? 'Google Wallet'
      : null;
}
