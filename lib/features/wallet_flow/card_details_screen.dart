import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wm_ui/components/app_card_settings.dart';
import 'package:wm_ui/wm_ui.dart';
import 'package:wm_core/wm_core.dart';
import '../../core/security/card_security_service.dart';
import '../../core/state/app_flow_scope.dart';
import 'add_to_wallet_screen.dart';
import 'dart:io' show Platform;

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
    final platform = PlatformInfo.current;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: colors.surfaceBackground,
            elevation: 0,
            title: Text(
              'Your Card',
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
                        isAuthenticating: _isAuthenticating,
                        onToggleReveal: _onToggleReveal,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: CircleActionButton(
                              icon: Icons.ac_unit,
                              label: 'Freeze',
                              onTap: () => debugPrint('Freeze'),
                            ),
                          ),
                          // Expanded(
                          //   child: CircleActionButton(
                          //     icon: Icons.crop_square_rounded,
                          //     label: 'Show details',
                          //     onTap: () => debugPrint('Show details'),
                          //   ),
                          // ),
                          Expanded(
                            child: CircleActionButton(
                              icon: Icons.speed,
                              label: 'Limits',
                              onTap: () => debugPrint('Limits'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton.primary(
                        label: platform.isIOS
                            ? 'Add to Apple Wallet'
                            : platform.isAndroid
                            ? 'Add to Google Wallet'
                            : 'Wallet unavailable on web',
                        icon: Icons.account_balance_wallet_outlined,
                        onPressed: _openWalletSetup,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      CardSettings(),
                    ],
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
  final bool isAuthenticating;
  final Future<void> Function() onToggleReveal;

  const _VirtualCardSurface({
    required this.account,
    required this.isRevealed,
    required this.isWalletReady,
    required this.isAuthenticating,
    required this.onToggleReveal,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'wiremit VISA',
                style: AppTypography.titleMedium.copyWith(color: Colors.white),
              ),

              // AppButton.primary(
              //   label: isRevealed ? 'Hide' : 'Show Details',
              //   isLoading: isAuthenticating,
              //   onPressed: onToggleReveal,
              // ),
              IconButton(
                onPressed: onToggleReveal,
                tooltip: isRevealed ? 'Show balance' : 'Hide balance',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isRevealed
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: Colors.white,
                ),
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

class PlatformInfo {
  final bool isAndroid;
  final bool isIOS;
  final bool isWeb;

  const PlatformInfo._({
    this.isAndroid = false,
    this.isIOS = false,
    this.isWeb = false,
  });

  static final PlatformInfo current = _detect();

  static PlatformInfo _detect() {
    try {
      return PlatformInfo._(
        isAndroid: Platform.isAndroid,
        isIOS: Platform.isIOS,
      );
    } on UnsupportedError {
      // dart:io's Platform isn't available on web
      return const PlatformInfo._(isWeb: true);
    }
  }
}
