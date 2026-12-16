// class CardDetails {
//   final String label;
//   final String last4;
//   final String expiry;

//   const CardDetails({
//     required this.label,
//     required this.last4,
//     required this.expiry,
//   });

//   String get displayTitle => '$label ending $last4';
// }

class CustomerAccount {
  final String id;
  final String customerName;
  final String? maskedPhoneNumber;
  final String currency;
  final int balanceCents;
  final CardDetails card;

  const CustomerAccount({
    required this.id,
    required this.customerName,
    this.maskedPhoneNumber,
    required this.currency,
    required this.balanceCents,
    required this.card,
  });

  /// Formats `124050` as `"1,240.50"` for tabular display widgets.
  String get formattedBalance {
    final isNegative = balanceCents < 0;
    final absCents = balanceCents.abs();
    final whole = absCents ~/ 100;
    final fraction = (absCents % 100).toString().padLeft(2, '0');

    final wholeWithCommas = whole.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );

    return '${isNegative ? '-' : ''}$wholeWithCommas.$fraction';
  }
}

class CardDetails {
  final String label;
  final String last4;
  final String expiry;
  final String fullPan;
  final String cvv;
  final bool walletEligible;

  const CardDetails({
    required this.label,
    required this.last4,
    required this.expiry,
    required this.fullPan,
    required this.cvv,
    this.walletEligible = true,
  });

  String get displayTitle => '$label ending $last4';

  String get displayTitleCardNumber => '••••  $last4';

  String get maskedPan => '••••  ••••  ••••  $last4';

  String get formattedFullPan {
    final digits = fullPan.replaceAll(RegExp(r'\D'), '');
    return digits
        .replaceAllMapped(RegExp(r'.{4}'), (match) => '${match.group(0)}  ')
        .trim();
  }

  /// Prevents sensitive PAN/CVV from ever appearing in logs or crash dumps.
  @override
  String toString() =>
      'CardDetails(label: $label, last4: $last4, expiry: $expiry)';
}
