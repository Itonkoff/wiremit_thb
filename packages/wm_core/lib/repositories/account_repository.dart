import '../models/activity_item.dart';
import '../models/customer_account.dart';

class ActivityPage {
  final List<ActivityItem> items;
  final int totalCount;
  final bool hasMore;

  const ActivityPage({
    required this.items,
    required this.totalCount,
    required this.hasMore,
  });
}

abstract interface class AccountRepository {
  Future<CustomerAccount> getAccount();

  Future<ActivityPage> getActivity({
    int offset = 0,
    int limit = 25,
    String? query,
    ActivityDirection? direction,
  });

  Future<ActivityItem?> getActivityById(String id);
}
