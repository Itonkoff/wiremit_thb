import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wm_ui/wm_ui.dart';
import 'package:wm_core/wm_core.dart';
import '../../core/security/card_security_service.dart';
import '../../core/state/app_flow_scope.dart';
import 'add_to_wallet_screen.dart';

class CardDetailsScreen extends StatefulWidget {
  final CustomerAccount account;
  final CardSecurityService? securityService;
  final VoidCallback? onContinueToConfirm;

  const CardDetailsScreen({
    super.key,
    required this.account,
    this.securityService,
    this.onContinueToConfirm,
  });

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen>
    with WidgetsBindingObserver {
  static const _revealDurationSeconds = 30;

  late final CardSecurityService _securityService;
  Timer? _autoHideTimer;

  bool _isRevealed = false;
  bool _isInBackground = false;
  bool _isAuthenticating = false;
  int _secondsRemaining = _revealDurationSeconds;

  @override
  void initState() {
    super.initState();
    _securityService = widget.securityService ?? CardSecurityService();
    WidgetsBinding.instance.addObserver(this);
    _securityService.setScreenSecurityEnabled(true);
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _securityService.setScreenSecurityEnabled(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final backgrounded =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;

    if (backgrounded) {
      // Immediately re-mask sensitive data & cover screen in app switcher
      _hideDetails();
      if (mounted) setState(() => _isInBackground = true);
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) setState(() => _isInBackground = false);
    }
  }

  Future<void> _onToggleReveal() async {
    if (_isRevealed) {
      _hideDetails();
      return;
    }

    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);

    final authenticated = await _securityService.authenticateToRevealCard();

    if (!mounted) return;
    setState(() => _isAuthenticating = false);

    if (!authenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication required to view card details.'),
        ),
      );
      return;
    }

    _startRevealWindow();
  }

  void _startRevealWindow() {
    _autoHideTimer?.cancel();
    setState(() {
      _isRevealed = true;
      _secondsRemaining = _revealDurationSeconds;
    });

    _autoHideTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        _hideDetails();
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  void _hideDetails() {
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    if (mounted &&
        (_isRevealed || _secondsRemaining != _revealDurationSeconds)) {
      setState(() {
        _isRevealed = false;
        _secondsRemaining = _revealDurationSeconds;
      });
    }
  }

  Future<void> _copyCardNumber() async {
    // Copies directly from model without logging anywhere
    await Clipboard.setData(ClipboardData(text: widget.account.card.fullPan));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Card number copied to clipboard.')),
    );
  }

  void _openWalletSetup() {
    _hideDetails();
    final onContinue = widget.onContinueToConfirm;
    if (onContinue != null) {
      onContinue();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddToWalletScreen(card: widget.account.card),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isWalletReady = context.flowState.isWalletReady;
    final card = widget.account.card;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: colors.surfaceBackground,
            elevation: 0,
            title: Text(
              'Card Details',
              style: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: AppSpacing.pagePadding,
                    children: [
                      // Virtual Card Surface
                      _VirtualCardSurface(
                        account: widget.account,
                        isRevealed: _isRevealed,
                        isWalletReady: isWalletReady,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Biometric Reveal Control + 30s Countdown Banner
                      AppCardTile(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isRevealed
                                  ? Icons.lock_open_rounded
                                  : Icons.fingerprint_rounded,
                              color: colors.brandPrimary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isRevealed
                                        ? 'Details visible'
                                        : 'Card details hidden',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    _isRevealed
                                        ? 'Auto-hiding in ${_secondsRemaining}s'
                                        : 'Unlock with biometrics to view number & CVV',
                                    style: AppTypography.caption.copyWith(
                                      color: colors.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppButton.secondary(
                              label: _isRevealed ? 'Hide' : 'Show Details',
                              isLoading: _isAuthenticating,
                              onPressed: _onToggleReveal,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Card Metadata Rows
                      Text(
                        'Card Information',
                        style: AppTypography.headingMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppCardTile(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          children: [
                            AppListRow(
                              title: 'Cardholder Name',
                              subtitle: widget.account.customerName,
                              leadingIcon: Icons.person_outline_rounded,
                            ),
                            Divider(
                              height: 1,
                              color: colors.textSecondary.withValues(
                                alpha: 0.12,
                              ),
                            ),
                            AppListRow(
                              title: 'Card Number',
                              subtitle: _isRevealed
                                  ? card.formattedFullPan
                                  : card.maskedPan,
                              leadingIcon: Icons.credit_card_outlined,
                              trailing: _isRevealed
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 18,
                                      ),
                                      tooltip: 'Copy card number',
                                      onPressed: _copyCardNumber,
                                    )
                                  : null,
                            ),
                            Divider(
                              height: 1,
                              color: colors.textSecondary.withValues(
                                alpha: 0.12,
                              ),
                            ),
                            AppListRow(
                              title: 'Expiry Date',
                              subtitle: card.expiry,
                              leadingIcon: Icons.calendar_today_outlined,
                            ),
                            Divider(
                              height: 1,
                              color: colors.textSecondary.withValues(
                                alpha: 0.12,
                              ),
                            ),
                            AppListRow(
                              title: 'Security Code (CVV)',
                              subtitle: _isRevealed ? card.cvv : '•••',
                              leadingIcon: Icons.shield_outlined,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: AppSpacing.pagePadding,
                  child: isWalletReady
                      ? AppCardTile(
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: colors.statusSuccess,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Wallet setup is complete for this demo card.',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : AppButton.primary(
                          label: 'Add to Wallet',
                          icon: Icons.account_balance_wallet_outlined,
                          expand: true,
                          onPressed: _openWalletSetup,
                        ),
                ),
              ],
            ),
          ),
        ),
        // Privacy Curtain for App Switcher / Background States
        if (_isInBackground)
          Positioned.fill(
            child: ColoredBox(
              color: colors.surfaceBackground,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 40,
                      color: colors.brandPrimary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Wiremit Card Protected',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _VirtualCardSurface extends StatelessWidget {
  final CustomerAccount account;
  final bool isRevealed;
  final bool isWalletReady;
  const _VirtualCardSurface({
    required this.account,
    required this.isRevealed,
    required this.isWalletReady,
  });
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final card = account.card;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.borderLg,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.brandPrimary,
            colors.brandPrimary.withValues(alpha: 0.82),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                card.label,
                style: AppTypography.titleMedium.copyWith(color: Colors.white),
              ),
              AppStatusChip(
                label: isWalletReady ? 'In Wallet (demo)' : 'Not in Wallet',
                status: isWalletReady ? AppStatus.success : AppStatus.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            isRevealed ? card.formattedFullPan : card.maskedPan,
            style: AppTypography.headingMedium.copyWith(
              color: Colors.white,
              letterSpacing: 1.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                account.customerName.toUpperCase(),
                style: AppTypography.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  letterSpacing: 1,
                ),
              ),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [
                  Text(
                    'EXP ${card.expiry}',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'CVV ${isRevealed ? card.cvv : '•••'}',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
