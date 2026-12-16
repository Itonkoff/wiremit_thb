import 'dart:math';
import '../models/activity_item.dart';
import '../models/customer_account.dart';

abstract final class SampleDataSeeder {
  static const int defaultSeed = 4417;
  static const int defaultActivityCount = 1000;

  static CustomerAccount defaultAccount({bool walletEligible = true}) {
    return CustomerAccount(
      id: 'cust_rudo_moyo',
      customerName: 'Rudo Moyo',
      maskedPhoneNumber: '+263 77 *** 4567',
      currency: 'USD',
      balanceCents: 124050, // USD 1,240.50
      card: CardDetails(
        label: 'Wiremit Visa',
        last4: '4417',
        expiry: '08/29',
        fullPan: '4532015112834417',
        cvv: '842',
        walletEligible: walletEligible,
      ),
    );
  }

  static const _merchants = [
    (
      title: 'Pick n Pay Borrowdale',
      category: 'Groceries',
      isCredit: false,
      minCents: 850,
      maxCents: 9500,
    ),
    (
      title: 'Wiremit Remittance In',
      category: 'Transfer',
      isCredit: true,
      minCents: 5000,
      maxCents: 45000,
    ),
    (
      title: 'Econet Airtime & Data',
      category: 'Utilities',
      isCredit: false,
      minCents: 200,
      maxCents: 2500,
    ),
    (
      title: 'Cafe Nush Avondale',
      category: 'Dining',
      isCredit: false,
      minCents: 450,
      maxCents: 3800,
    ),
    (
      title: 'ZESA Prepaid Token',
      category: 'Utilities',
      isCredit: false,
      minCents: 1500,
      maxCents: 8000,
    ),
    (
      title: 'TotalEnergies Fuel',
      category: 'Transport',
      isCredit: false,
      minCents: 2000,
      maxCents: 7500,
    ),
    (
      title: 'Client Invoice Payout',
      category: 'Income',
      isCredit: true,
      minCents: 12000,
      maxCents: 65000,
    ),
    (
      title: 'Netflix Subscription',
      category: 'Entertainment',
      isCredit: false,
      minCents: 999,
      maxCents: 1599,
    ),
    (
      title: 'Chicken Inn Drive-Thru',
      category: 'Dining',
      isCredit: false,
      minCents: 550,
      maxCents: 2400,
    ),
    (
      title: 'Card Top-Up',
      category: 'Transfer',
      isCredit: true,
      minCents: 2500,
      maxCents: 20000,
    ),
  ];

  static List<ActivityItem> generateActivity({
    int count = defaultActivityCount,
    int seed = defaultSeed,
    DateTime? anchorDate,
  }) {
    final rng = Random(seed);
    var cursor = anchorDate ?? DateTime(2026, 12, 12, 18, 30);

    return List<ActivityItem>.generate(count, (index) {
      final template = _merchants[rng.nextInt(_merchants.length)];
      final amountCents =
          template.minCents +
          rng.nextInt(template.maxCents - template.minCents + 1);

      // Step backwards in time between 25 minutes and 9 hours per item
      cursor = cursor.subtract(Duration(minutes: 25 + rng.nextInt(515)));

      // ~92% completed, ~5% pending, ~3% failed
      final statusRoll = rng.nextInt(100);
      final status = statusRoll < 92
          ? ActivityStatus.completed
          : (statusRoll < 97 ? ActivityStatus.pending : ActivityStatus.failed);

      return ActivityItem(
        id: 'act_${(index + 1).toString().padLeft(4, '0')}',
        title: template.title,
        category: template.category,
        currency: 'USD',
        amountCents: amountCents,
        direction: template.isCredit
            ? ActivityDirection.credit
            : ActivityDirection.debit,
        status: status,
        timestamp: cursor,
      );
    }, growable: false);
  }
}
