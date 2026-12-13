import '../models/activity_item.dart';
import '../models/customer_account.dart';
import '../seed/sample_data_seeder.dart';
import 'account_repository.dart';

class SeededAccountRepository implements AccountRepository {
  final CustomerAccount _account;
  final List<ActivityItem> _items;
  final Duration simulatedLatency;

  SeededAccountRepository({
    CustomerAccount? account,
    List<ActivityItem>? items,
    this.simulatedLatency = const Duration(milliseconds: 120),
  }) : _account = account ?? SampleDataSeeder.defaultAccount(),
       _items = items ?? SampleDataSeeder.generateActivity();

  @override
  Future<CustomerAccount> getAccount() async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    return _account;
  }

  @override
  Future<ActivityPage> getActivity({
    int offset = 0,
    int limit = 25,
    String? query,
    ActivityDirection? direction,
  }) async {
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }

    Iterable<ActivityItem> filtered = _items;

    if (direction != null) {
      filtered = filtered.where((item) => item.direction == direction);
    }

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      filtered = filtered.where(
        (item) =>
            item.title.toLowerCase().contains(q) ||
            item.category.toLowerCase().contains(q),
      );
    }

    final matchedList = filtered.toList(growable: false);
    final safeOffset = offset.clamp(0, matchedList.length);
    final end = (safeOffset + limit).clamp(0, matchedList.length);

    return ActivityPage(
      items: matchedList.sublist(safeOffset, end),
      totalCount: matchedList.length,
      hasMore: end < matchedList.length,
    );
  }

  @override
  Future<ActivityItem?> getActivityById(String id) async {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
