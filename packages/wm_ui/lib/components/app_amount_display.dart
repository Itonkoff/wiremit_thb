import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

enum AmountSize { large, medium, small }

class AppAmountDisplay extends StatelessWidget {
  final String currencySymbol;
  final String amount;
  final AmountSize size;
  final Color? color;

  const AppAmountDisplay({
    super.key,
    this.currencySymbol = '\$',
    required this.amount,
    this.size = AmountSize.large,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final resolvedColor = color ?? colors.textPrimary;

    final baseStyle = switch (size) {
      AmountSize.large => AppTypography.headingLarge,
      AmountSize.medium => AppTypography.headingMedium,
      AmountSize.small => AppTypography.titleMedium,
    };

    final tabularStyle = baseStyle.copyWith(
      color: resolvedColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: currencySymbol,
            style: tabularStyle.copyWith(
              fontSize: (baseStyle.fontSize ?? 16) * 0.72,
              fontWeight: FontWeight.w500,
              color: colors.textSecondary,
            ),
          ),
          TextSpan(text: amount, style: tabularStyle),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
