import 'package:flutter/material.dart';
import 'package:wiremit_thb/core/state/app_flow_scope.dart';
import 'package:wiremit_thb/features/identity_verification/identity_verification_screen.dart';
import 'package:wiremit_thb/features/wallet_flow/card_details_screen.dart';
import 'package:wm_ui/wm_ui.dart';
import 'package:wm_core/wm_core.dart';
import 'dashboard_controller.dart';
import 'widgets/dashboard_skeleton.dart';

class DashboardScreen extends StatelessWidget {
  final DashboardController controller;
  final VoidCallback? onViewAllActivity;

  const DashboardScreen({
    super.key,
    required this.controller,
    this.onViewAllActivity,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final account = controller.account;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: colors.surfaceBackground,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  account?.customerName ?? 'Wiremit',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          body: _buildBody(context, colors),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AppColors colors) {
    // 1. Loading Skeleton State
    if (controller.isLoading && controller.account == null) {
      return const DashboardSkeleton();
    }

    // 2. Error State with Retry
    if (controller.errorMessage != null && controller.account == null) {
      return Center(
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: AppCardTile(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 40,
                  color: colors.statusError,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Something went wrong',
                  style: AppTypography.headingMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  controller.errorMessage!,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton.primary(
                  label: 'Try Again',
                  icon: Icons.refresh,
                  expand: true,
                  onPressed: () => controller.load(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final account = controller.account!;

    // 3. Loaded State with Pull-to-Refresh
    return RefreshIndicator(
      color: colors.brandPrimary,
      backgroundColor: colors.surfaceCard,
      onRefresh: () => controller.load(isRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          // Balance & Card Summary Tile
          _BalanceCard(
            account: account,
            isHidden: controller.isBalanceHidden,
            onToggleVisibility: controller.toggleBalanceVisibility,
          ),
          const SizedBox(height: AppSpacing.md),
          const _IdentityVerificationCard(),
          const SizedBox(height: AppSpacing.xl),

          // Recent Activity Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Activity',
                style: AppTypography.headingMedium.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              if (onViewAllActivity != null)
                AppButton.text(label: 'See All', onPressed: onViewAllActivity),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Activity List Card
          AppCardTile(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (int i = 0; i < controller.recentActivity.length; i++) ...[
                  _ActivityRowTile(item: controller.recentActivity[i]),
                  if (i < controller.recentActivity.length - 1)
                    Divider(
                      height: 1,
                      color: colors.textSecondary.withValues(alpha: 0.12),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityVerificationCard extends StatelessWidget {
  const _IdentityVerificationCard();

  @override
  Widget build(BuildContext context) {
    final status = context.flowState.identityStatus;
    final (label, chipStatus) = switch (status) {
      IdentityStatus.unverified => ('Unverified', AppStatus.neutral),
      IdentityStatus.pendingReview => ('Submitted (demo)', AppStatus.info),
      IdentityStatus.verified => ('Verified', AppStatus.success),
      IdentityStatus.rejected => ('Try again', AppStatus.error),
    };

    return AppCardTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppListRow(
            title: 'Identity verification',
            leadingIcon: Icons.verified_user_outlined,
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              AppStatusChip(label: label, status: chipStatus),
              if (status == IdentityStatus.unverified ||
                  status == IdentityStatus.rejected)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const IdentityVerificationScreen(),
                    ),
                  ),
                  child: const Text('Verify Identity'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final CustomerAccount account;
  final bool isHidden;
  final VoidCallback onToggleVisibility;

  const _BalanceCard({
    required this.account,
    required this.isHidden,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final walletStatus = context.flowState.walletStatus;

    void openCardDetails() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CardDetailsScreen(account: account),
        ),
      );
    }

    final (walletLabel, status) = switch (walletStatus) {
      WalletStatus.notProvisioned => ('Not in Wallet', AppStatus.neutral),
      WalletStatus.provisioning => ('Adding to Wallet', AppStatus.info),
      WalletStatus.active => ('In Wallet (demo)', AppStatus.success),
      WalletStatus.suspended => ('Wallet suspended', AppStatus.error),
    };

    return AppCardTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Balance',
                style: AppTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              IconButton(
                onPressed: onToggleVisibility,
                tooltip: isHidden ? 'Show balance' : 'Hide balance',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isHidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          AnimatedSwitcher(
            duration: AppMotion.fast,
            child: isHidden
                ? Text(
                    '${account.currency} ••••••',
                    key: const ValueKey('hidden'),
                    style: AppTypography.headingLarge.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 2,
                    ),
                  )
                : AppAmountDisplay(
                    key: const ValueKey('visible'),
                    currencySymbol: '${account.currency} ',
                    amount: account.formattedBalance,
                    size: AmountSize.large,
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Divider(
            height: 1,
            color: colors.textSecondary.withValues(alpha: 0.12),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppListRow(
                  title: account.card.displayTitle,
                  subtitle: 'Exp ${account.card.expiry}',
                  leadingIcon: Icons.credit_card_outlined,
                ),
              ),
              TextButton(
                onPressed: openCardDetails,
                child: const Text('Manage'),
              ),
            ],
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              AppStatusChip(label: walletLabel, status: status),
              if (walletStatus != WalletStatus.active)
                TextButton(
                  onPressed: openCardDetails,
                  child: const Text('Add to Wallet'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityRowTile extends StatelessWidget {
  final ActivityItem item;

  const _ActivityRowTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isCredit = item.direction == ActivityDirection.credit;

    return AppListRow(
      title: item.title,
      subtitle: '${item.category} • ${_formatDate(item.timestamp)}',
      leadingIcon: isCredit
          ? Icons.south_west_rounded
          : Icons.north_east_rounded,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppAmountDisplay(
            currencySymbol: '${item.currency} ',
            amount: item.signedFormattedAmount,
            size: AmountSize.small,
            color: isCredit ? colors.statusSuccess : colors.textPrimary,
          ),
          if (item.status != ActivityStatus.completed) ...[
            const SizedBox(height: 2),
            AppStatusChip(
              label: item.status == ActivityStatus.pending
                  ? 'Pending'
                  : 'Failed',
              status: item.status == ActivityStatus.pending
                  ? AppStatus.info
                  : AppStatus.error,
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]}, $hour:$minute';
  }
}
