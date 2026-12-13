import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wm_core/wm_core.dart';

class DashboardController extends ChangeNotifier {
  static const _hideBalanceKey = 'dashboard_hide_balance';

  final AccountRepository _repository;
  final SharedPreferences _prefs;

  bool _isLoading = true;
  String? _errorMessage;
  CustomerAccount? _account;
  List<ActivityItem> _recentActivity = const [];
  bool _isBalanceHidden = false;

  DashboardController._({
    required AccountRepository repository,
    required SharedPreferences prefs,
    required bool initialHideBalance,
  }) : _repository = repository,
       _prefs = prefs,
       _isBalanceHidden = initialHideBalance;

  static Future<DashboardController> create({
    required AccountRepository repository,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final hideBalance = prefs.getBool(_hideBalanceKey) ?? false;

    final controller = DashboardController._(
      repository: repository,
      prefs: prefs,
      initialHideBalance: hideBalance,
    );

    // Kick off initial load without blocking app startup
    controller.load();
    return controller;
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  CustomerAccount? get account => _account;
  List<ActivityItem> get recentActivity => _recentActivity;
  bool get isBalanceHidden => _isBalanceHidden;

  Future<void> load({bool isRefresh = false}) async {
    if (!isRefresh) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final results = await Future.wait([
        _repository.getAccount(),
        _repository.getActivity(offset: 0, limit: 15),
      ]);

      _account = results[0] as CustomerAccount;
      _recentActivity = (results[1] as ActivityPage).items;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Unable to load your account details. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleBalanceVisibility() async {
    _isBalanceHidden = !_isBalanceHidden;
    notifyListeners();
    await _prefs.setBool(_hideBalanceKey, _isBalanceHidden);
  }
}
