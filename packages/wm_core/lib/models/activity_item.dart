enum ActivityDirection { credit, debit }

enum ActivityStatus { completed, pending, failed }

class ActivityItem {
  final String id;
  final String title;
  final String category;
  final String currency;
  final int amountCents;
  final ActivityDirection direction;
  final ActivityStatus status;
  final DateTime timestamp;

  const ActivityItem({
    required this.id,
    required this.title,
    required this.category,
    required this.currency,
    required this.amountCents,
    required this.direction,
    required this.status,
    required this.timestamp,
  });

  /// Formats amount without currency symbol (e.g. `"42.50"`).
  String get formattedAmount {
    final whole = amountCents ~/ 100;
    final fraction = (amountCents % 100).toString().padLeft(2, '0');
    final wholeWithCommas = whole.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '$wholeWithCommas.$fraction';
  }

  /// Includes directional sign (e.g. `"+250.00"` or `"-18.75"`).
  String get signedFormattedAmount =>
      '${direction == ActivityDirection.credit ? '+' : '-'}$formattedAmount';
}
