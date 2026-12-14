import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum _ButtonVariant { primary, secondary, text }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final _ButtonVariant _variant;

  const AppButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = false,
  }) : _variant = _ButtonVariant.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = false,
  }) : _variant = _ButtonVariant.secondary;

  const AppButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = false,
  }) : _variant = _ButtonVariant.text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final child = isLoading
        ? SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _variant == _ButtonVariant.primary
                  ? colors.onBrand
                  : colors.brandPrimary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.labelMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );

    final baseStyle = ButtonStyle(
      animationDuration: AppMotion.fast,
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 64, 48),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
      ),
    );

    return switch (_variant) {
      _ButtonVariant.primary => FilledButton(
        onPressed: effectiveOnPressed,
        style: baseStyle.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return colors.brandPrimary.withValues(alpha: 0.38);
            }
            return colors.brandPrimary;
          }),
          foregroundColor: WidgetStatePropertyAll(colors.onBrand),
        ),
        child: child,
      ),
      _ButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: baseStyle.copyWith(
          foregroundColor: WidgetStatePropertyAll(colors.brandPrimary),
          side: WidgetStateProperty.resolveWith((states) {
            final color = states.contains(WidgetState.disabled)
                ? colors.brandPrimary.withValues(alpha: 0.38)
                : colors.brandPrimary;
            return BorderSide(color: color, width: 1.5);
          }),
        ),
        child: child,
      ),
      _ButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        style: baseStyle.copyWith(
          foregroundColor: WidgetStatePropertyAll(colors.brandPrimary),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
          ),
        ),
        child: child,
      ),
    };
  }
}
