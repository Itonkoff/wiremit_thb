import 'package:flutter/widgets.dart';
import 'package:wm_core/wm_core.dart';

/// Holds global session and wallet provisioning state across the app.
class AppSessionController extends ChangeNotifier {
  CustomerAccount? _activeAccount;
  WalletStatus _walletStatus;

  AppSessionController({
    CustomerAccount? initialAccount,
    WalletStatus initialWalletStatus = WalletStatus.notProvisioned,
  }) : _activeAccount = initialAccount,
       _walletStatus = initialWalletStatus;

  CustomerAccount? get activeAccount => _activeAccount;
  WalletStatus get walletStatus => _walletStatus;

  void setActiveAccount(CustomerAccount? account) {
    if (_activeAccount == account) return;
    _activeAccount = account;
    notifyListeners();
  }

  void updateWalletStatus(WalletStatus status) {
    if (_walletStatus == status) return;
    _walletStatus = status;
    notifyListeners();
  }
}

class AppSessionScope extends InheritedNotifier<AppSessionController> {
  const AppSessionScope({
    super.key,
    required AppSessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppSessionController watch(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSessionScope>();
    assert(
      scope != null,
      'No AppSessionScope found in widget tree. Wrap your MaterialApp in AppSessionScope.',
    );
    return scope!.notifier!;
  }

  static AppSessionController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppSessionScope>();
    assert(
      scope != null,
      'No AppSessionScope found in widget tree. Wrap your MaterialApp in AppSessionScope.',
    );
    return scope!.notifier!;
  }
}
