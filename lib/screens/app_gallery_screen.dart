import 'package:flutter/material.dart';
import 'package:wm_ui/components/app_amount_display.dart';
import 'package:wm_ui/components/app_button.dart';
import 'package:wm_ui/components/app_card_tile.dart';
import 'package:wm_ui/components/app_list_row.dart';
import 'package:wm_ui/components/app_status_chip.dart';
import 'package:wm_ui/components/app_step_indicator.dart';
import 'package:wm_ui/theme/theme_controller.dart';
import 'package:wm_ui/theme/app_theme_switch.dart';
import 'package:wm_ui/tokens/app_colors.dart';
import 'package:wm_ui/tokens/app_spacing.dart';
import 'package:wm_ui/tokens/app_typography.dart';

class AppGalleryScreen extends StatefulWidget {
  final ThemeController themeController;

  const AppGalleryScreen({super.key, required this.themeController});

  @override
  State<AppGalleryScreen> createState() => _AppGalleryScreenState();
}

class _AppGalleryScreenState extends State<AppGalleryScreen> {
  int _currentStep = 2;
  bool _isButtonLoading = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Design System Gallery',
          style: AppTypography.titleMedium.copyWith(color: colors.textPrimary),
        ),
        backgroundColor: colors.surfaceBackground,
        elevation: 0,
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          // 0. Live Theme Switcher
          _GallerySection(
            title: 'Theme & Surface Mode',
            subtitle:
                'Test WCAG contrast across System, Light, and Dark modes.',
            child: AppThemeSwitch(controller: widget.themeController),
          ),

          // 1. Typography & Tabular Amounts
          _GallerySection(
            title: 'Amount Display (Tabular Figures)',
            subtitle:
                'Fixed-width digits prevent layout jitter during live updates.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                AppAmountDisplay(amount: '12,480.50', size: AmountSize.large),
                SizedBox(height: AppSpacing.xs),
                AppAmountDisplay(amount: '1,111.11', size: AmountSize.medium),
                SizedBox(height: AppSpacing.xs),
                AppAmountDisplay(amount: '8,888.88', size: AmountSize.small),
              ],
            ),
          ),

          // 2. Buttons
          _GallerySection(
            title: 'Buttons',
            subtitle: 'Primary, Secondary, Text, and loading states.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppButton.primary(
                  label: 'Primary Action',
                  icon: Icons.arrow_forward,
                  isLoading: _isButtonLoading,
                  expand: true,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton.secondary(
                  label: 'Secondary Action',
                  isLoading: _isButtonLoading,
                  expand: true,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppButton.text(label: 'Text Action', onPressed: () {}),
                    AppButton.text(
                      label: _isButtonLoading ? 'Stop Loading' : 'Test Loading',
                      onPressed: () {
                        setState(() => _isButtonLoading = !_isButtonLoading);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 3. Status Chips
          _GallerySection(
            title: 'Status Chips',
            subtitle: 'Semantic feedback badges with 12% alpha backgrounds.',
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: const [
                AppStatusChip(
                  label: 'Completed',
                  status: AppStatus.success,
                  icon: Icons.check_circle_outline,
                ),
                AppStatusChip(
                  label: 'Failed',
                  status: AppStatus.error,
                  icon: Icons.error_outline,
                ),
                AppStatusChip(
                  label: 'Processing',
                  status: AppStatus.info,
                  icon: Icons.sync,
                ),
                AppStatusChip(label: 'Draft', status: AppStatus.neutral),
              ],
            ),
          ),

          // 4. Step Indicator
          _GallerySection(
            title: 'Step Indicator',
            subtitle: 'Animated progress segments using AppMotion tokens.',
            child: Column(
              children: [
                AppStepIndicator(totalSteps: 4, currentStep: _currentStep),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton.text(
                      label: 'Back',
                      onPressed: _currentStep > 1
                          ? () => setState(() => _currentStep--)
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AppButton.secondary(
                      label: 'Next Step',
                      onPressed: _currentStep < 4
                          ? () => setState(() => _currentStep++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 5. Card Tile & List Rows
          _GallerySection(
            title: 'Card Tile & List Rows',
            subtitle: 'Composable surface containers with hairline borders.',
            child: AppCardTile(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  AppListRow(
                    title: 'Coffee Roasters',
                    subtitle: 'Today, 09:42 AM',
                    leadingIcon: Icons.local_cafe_outlined,
                    trailing: const AppAmountDisplay(
                      amount: '6.50',
                      size: AmountSize.small,
                    ),
                    onTap: () {},
                  ),
                  Divider(
                    height: 1,
                    color: colors.textSecondary.withValues(alpha: 0.12),
                  ),
                  AppListRow(
                    title: 'Monthly Transfer',
                    subtitle: 'Scheduled',
                    leadingIcon: Icons.swap_horiz,
                    trailing: const AppStatusChip(
                      label: 'Active',
                      status: AppStatus.success,
                    ),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),

          // -----------------------------------------------------------------
          // ADD FUTURE COMPONENTS BELOW AS YOU BUILD THEM:
          // - Code Input (OTP)
          // - Segmented Control
          // - Camera Frame
          // - Wallet Button
          // -----------------------------------------------------------------
        ],
      ),
    );
  }
}

class _GallerySection extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _GallerySection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.headingMedium.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
