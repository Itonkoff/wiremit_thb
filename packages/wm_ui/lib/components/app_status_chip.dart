import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum AppStatus { success, error, info, neutral }

class AppStatusChip extends StatelessWidget {
  final String label;
  final AppStatus status;
  final IconData? icon;

  const AppStatusChip({
    super.key,
    required this.label,
    this.status = AppStatus.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final foreground = switch (status) {
      AppStatus.success => colors.statusSuccess,
      AppStatus.error => colors.statusError,
      AppStatus.info => colors.brandPrimary,
      AppStatus.neutral => colors.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.12),
        borderRadius: AppRadius.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
