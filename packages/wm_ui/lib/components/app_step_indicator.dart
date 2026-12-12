import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class AppStepIndicator extends StatelessWidget {
  final int totalSteps;
  final int currentStep; // 1-indexed (e.g., 1 of 4)
  final String? stepLabel;

  const AppStepIndicator({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    this.stepLabel,
  }) : assert(totalSteps > 0),
       assert(currentStep >= 1 && currentStep <= totalSteps);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              stepLabel ?? 'Step $currentStep of $totalSteps',
              style: AppTypography.labelMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            Text(
              '${((currentStep / totalSteps) * 100).round()}%',
              style: AppTypography.caption.copyWith(
                color: colors.brandPrimary,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: List.generate(totalSteps, (index) {
            final isCompletedOrActive = (index + 1) <= currentStep;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == totalSteps - 1 ? 0 : AppSpacing.xxs,
                ),
                child: AnimatedContainer(
                  duration: AppMotion.normal,
                  curve: AppMotion.easeStandard,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isCompletedOrActive
                        ? colors.brandPrimary
                        : colors.textSecondary.withValues(alpha: 0.20),
                    borderRadius: AppRadius.borderFull,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
