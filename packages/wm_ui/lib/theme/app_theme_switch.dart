import 'package:flutter/material.dart';
import '../theme/theme_controller.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class AppThemeSwitch extends StatelessWidget {
  final ThemeController controller;

  const AppThemeSwitch({super.key, required this.controller});

  static const _options = [
    (
      mode: ThemeMode.system,
      label: 'System',
      icon: Icons.brightness_auto_outlined,
    ),
    (mode: ThemeMode.light, label: 'Light', icon: Icons.light_mode_outlined),
    (mode: ThemeMode.dark, label: 'Dark', icon: Icons.dark_mode_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: controller,
      builder: (context, selectedMode, _) {
        final selectedIndex = _options.indexWhere(
          (o) => o.mode == selectedMode,
        );

        return Container(
          height: 44,
          padding: const EdgeInsets.all(AppSpacing.xxs),
          decoration: BoxDecoration(
            color: colors.textSecondary.withValues(alpha: 0.12),
            borderRadius: AppRadius.borderMd,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final segmentWidth = constraints.maxWidth / _options.length;

              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: AppMotion.fast,
                    curve: AppMotion.easeStandard,
                    left: selectedIndex * segmentWidth,
                    top: 0,
                    bottom: 0,
                    width: segmentWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceCard,
                        borderRadius: AppRadius.borderSm,
                        border: Border.all(
                          color: colors.textSecondary.withValues(alpha: 0.16),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: _options.map((option) {
                      final isSelected = option.mode == selectedMode;
                      final foreground = isSelected
                          ? colors.brandPrimary
                          : colors.textSecondary;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => controller.setThemeMode(option.mode),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(option.icon, size: 16, color: foreground),
                                const SizedBox(width: AppSpacing.xxs),
                                Text(
                                  option.label,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: foreground,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
