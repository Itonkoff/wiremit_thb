import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wm_core/wm_core.dart';

class AppFlowController extends ValueNotifier<AppFlowState> {
  static const _identityKey = 'app_flow_identity_status';
  static const _walletKey = 'app_flow_wallet_status';

  final SharedPreferences _prefs;

  AppFlowController._(this._prefs, super.initialState);

  static Future<AppFlowController> create() async {
    final prefs = await SharedPreferences.getInstance();

    final savedIdentity = prefs.getString(_identityKey);
    final savedWallet = prefs.getString(_walletKey);

    final identityStatus = IdentityStatus.values.firstWhere(
      (s) => s.name == savedIdentity,
      orElse: () => IdentityStatus.unverified,
    );

    final walletStatus = WalletStatus.values.firstWhere(
      (s) => s.name == savedWallet,
      orElse: () => WalletStatus.notProvisioned,
    );

    return AppFlowController._(
      prefs,
      AppFlowState(identityStatus: identityStatus, walletStatus: walletStatus),
    );
  }

  /// Called by the Identity Verification flow as steps complete.
  Future<void> setIdentityStatus(
    IdentityStatus status, {
    String? failureReason,
  }) async {
    final saved = await _prefs.setString(_identityKey, status.name);
    if (!saved) throw Exception('Could not save identity status');
    value = value.copyWith(
      identityStatus: status,
      identityFailureReason: failureReason,
      clearIdentityError: failureReason == null,
    );
  }

  /// Called by the Wallet Provisioning flow as steps complete.
  Future<void> setWalletStatus(
    WalletStatus status, {
    String? failureReason,
  }) async {
    final saved = await _prefs.setString(_walletKey, status.name);
    if (!saved) throw Exception('Could not save wallet status');
    value = value.copyWith(
      walletStatus: status,
      walletFailureReason: failureReason,
      clearWalletError: failureReason == null,
    );
  }

  /// Resets both flows back to initial state (useful for testing/gallery).
  Future<void> resetAll() async {
    value = const AppFlowState();
    await _prefs.remove(_identityKey);
    await _prefs.remove(_walletKey);
  }
}
