import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wm_core/wm_core.dart';

class DashboardController extends ChangeNotifier {
  static const _hideBalanceKey = 'dashboard_hide_balance';
  static const _recentActivityLimit = 15;

  final AccountRepository _repository;
  final SharedPreferences _prefs;

  bool _isLoading = false;
  String? _errorMessage;
  CustomerAccount? _account;
  ActivityPage _activityPage = const ActivityPage(
    items: [],
    totalCount: 0,
    hasMore: false,
  );
  bool _isLoadingAllActivity = false;
  bool _isShowingAllActivity = false;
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
  List<ActivityItem> get activity => _activityPage.items;
  bool get hasMoreActivity => _activityPage.hasMore;
  bool get isLoadingAllActivity => _isLoadingAllActivity;
  bool get isShowingAllActivity => _isShowingAllActivity;
  bool get isBalanceHidden => _isBalanceHidden;

  Future<void> load({bool isRefresh = false}) async {
    if (_isLoading || _isLoadingAllActivity) return;

    _isLoading = true;
    if (!isRefresh) {
      _errorMessage = null;
    }
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getAccount(),
        _isShowingAllActivity
            ? _getAllActivity()
            : _repository.getActivity(limit: _recentActivityLimit),
      ]);

      _account = results[0] as CustomerAccount;
      _activityPage = results[1] as ActivityPage;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Unable to load your account details. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> showAllActivity() async {
    if (_isLoading || _isLoadingAllActivity || !hasMoreActivity) return true;

    _isLoadingAllActivity = true;
    notifyListeners();
    try {
      _activityPage = await _getAllActivity();
      _isShowingAllActivity = true;
      return true;
    } catch (_) {
      return false;
    } finally {
      _isLoadingAllActivity = false;
      notifyListeners();
    }
  }

  Future<ActivityPage> _getAllActivity() async {
    var page = await _repository.getActivity(
      limit: max(_recentActivityLimit, _activityPage.totalCount),
    );
    if (!page.hasMore) return page;

    final items = [...page.items];
    while (page.hasMore) {
      page = await _repository.getActivity(
        offset: items.length,
        limit: page.totalCount - items.length,
      );
      items.addAll(page.items);
    }

    return ActivityPage(items: items, totalCount: items.length, hasMore: false);
  }

  Future<void> toggleBalanceVisibility() async {
    _isBalanceHidden = !_isBalanceHidden;
    notifyListeners();
    await _prefs.setBool(_hideBalanceKey, _isBalanceHidden);
  }
}
