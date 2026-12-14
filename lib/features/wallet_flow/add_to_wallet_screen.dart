import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wm_core/wm_core.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/state/app_flow_scope.dart';

enum _WalletStep {
  summary,
  terms,
  verification,
  adding,
  added,
  tooManyAttempts,
  ineligible,
  saveFailed,
}

class AddToWalletScreen extends StatefulWidget {
  const AddToWalletScreen({super.key, required this.card});

  final CardDetails card;

  @override
  State<AddToWalletScreen> createState() => _AddToWalletScreenState();
}

class _AddToWalletScreenState extends State<AddToWalletScreen> {
  static const _demoCode = '123456';
  static const _resendSeconds = 30;
  static const _maxAttempts = 3;

  final _codeController = TextEditingController();
  _WalletStep _step = _WalletStep.summary;
  Timer? _resendTimer;
  int? _secondsUntilResend;
  int _wrongAttempts = 0;
  String? _codeError;
  bool _codeResent = false;

  String? get _platformWalletName =>
      switch (kIsWeb ? null : defaultTargetPlatform) {
        TargetPlatform.iOS => 'Apple Wallet',
        TargetPlatform.android => 'Google Wallet',
        _ => null,
      };

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _showTerms() {
    setState(() {
      _step = widget.card.walletEligible
          ? _WalletStep.terms
          : _WalletStep.ineligible;
    });
  }

  void _acceptTerms() {
    setState(() => _step = _WalletStep.verification);
    if (_secondsUntilResend == null) _startResendTimer();
  }

  void _startResendTimer() {
    setState(() => _secondsUntilResend = _resendSeconds);
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = (_resendSeconds - timer.tick).clamp(0, _resendSeconds);
      setState(() => _secondsUntilResend = remaining);
      if (remaining == 0) timer.cancel();
    });
  }

  void _resendCode() {
    if (_secondsUntilResend != 0) return;
    _codeController.clear();
    _codeError = null;
    _codeResent = true;
    _startResendTimer();
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text;
    if (_step != _WalletStep.verification || code.length != _demoCode.length) {
      return;
    }

    if (code == _demoCode) {
      FocusScope.of(context).unfocus();
      _codeController.clear();
      await _addCard();
      return;
    }

    final attemptsLeft = _maxAttempts - ++_wrongAttempts;
    _codeController.clear();
    if (attemptsLeft == 0) {
      FocusScope.of(context).unfocus();
      _resendTimer?.cancel();
      setState(() => _step = _WalletStep.tooManyAttempts);
      return;
    }

    setState(() {
      _codeError = attemptsLeft == 1
          ? 'Incorrect code. 1 attempt left.'
          : 'Incorrect code. $attemptsLeft attempts left.';
    });
  }

  Future<void> _addCard() async {
    final flowController = context.flowController;
    _resendTimer?.cancel();
    setState(() => _step = _WalletStep.adding);

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    try {
      await flowController.setWalletStatus(WalletStatus.active);
      if (mounted) setState(() => _step = _WalletStep.added);
    } on Exception {
      if (mounted) setState(() => _step = _WalletStep.saveFailed);
    }
  }

  void _goBack(bool didPop, void result) {
    if (didPop) return;
    switch (_step) {
      case _WalletStep.terms:
        setState(() => _step = _WalletStep.summary);
      case _WalletStep.verification:
        FocusScope.of(context).unfocus();
        setState(() => _step = _WalletStep.terms);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final stepNumber = switch (_step) {
      _WalletStep.summary => 1,
      _WalletStep.terms => 2,
      _WalletStep.verification => 3,
      _ => null,
    };
    final action = _buildAction();

    return PopScope<void>(
      canPop: switch (_step) {
        _WalletStep.terms ||
        _WalletStep.verification ||
        _WalletStep.adding => false,
        _ => true,
      },
      onPopInvokedWithResult: _goBack,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Add to Wallet', style: AppTypography.titleMedium),
          backgroundColor: colors.surfaceBackground,
          automaticallyImplyLeading: false,
          leading: _step == _WalletStep.adding
              ? null
              : BackButton(onPressed: () => Navigator.of(context).maybePop()),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      key: ValueKey(_step),
                      padding: AppSpacing.pagePadding,
                      children: [
                        if (stepNumber != null) ...[
                          AppStepIndicator(
                            totalSteps: 3,
                            currentStep: stepNumber,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                        ..._buildStep(context),
                      ],
                    ),
                  ),
                  if (action != null)
                    Padding(padding: AppSpacing.pagePadding, child: action),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep(BuildContext context) {
    final colors = context.colors;
    final walletName = _platformWalletName ?? 'your digital wallet';

    return switch (_step) {
      _WalletStep.summary => [
        _heading('Confirm your card'),
        _description('Review the card you want to add to $walletName.'),
        const SizedBox(height: AppSpacing.lg),
        _cardSummary(),
        const SizedBox(height: AppSpacing.md),
        _description('This demo simulates wallet setup on this device.'),
      ],
      _WalletStep.terms => [
        _heading('Wallet terms'),
        _description('Review the terms for this demo before continuing.'),
        const SizedBox(height: AppSpacing.lg),
        AppCardTile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _description('This setup uses your sample Wiremit card.'),
              const SizedBox(height: AppSpacing.sm),
              _description('Verification uses a demo code shown in the app.'),
              const SizedBox(height: AppSpacing.sm),
              _description('Your wallet status is saved locally in Wiremit.'),
            ],
          ),
        ),
      ],
      _WalletStep.verification => [
        _heading('Verify your card'),
        _description('Enter the 6-digit demo code $_demoCode.'),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _codeController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_demoCode.length),
          ],
          onChanged: (_) => setState(() => _codeError = null),
          onSubmitted: (_) => _verifyCode(),
          style: AppTypography.headingMedium.copyWith(letterSpacing: 6),
          decoration: InputDecoration(
            labelText: 'Verification code',
            border: const OutlineInputBorder(),
            errorText: _codeError,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton.text(
            label: _secondsUntilResend == 0
                ? 'Resend code'
                : 'Resend code in ${_secondsUntilResend}s',
            onPressed: _secondsUntilResend == 0 ? _resendCode : null,
          ),
        ),
        if (_codeResent)
          Semantics(liveRegion: true, child: _description('Demo code resent.')),
      ],
      _WalletStep.adding => [
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: CircularProgressIndicator(
            color: colors.brandPrimary,
            semanticsLabel: 'Adding card',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _outcome('Adding your card', 'This usually takes a few seconds.'),
      ],
      _WalletStep.added => [
        _outcome(
          'Card added',
          'Your demo wallet status is now active.',
          icon: Icons.check_circle_outline_rounded,
          color: colors.statusSuccess,
        ),
        const SizedBox(height: AppSpacing.lg),
        _cardSummary(),
      ],
      _WalletStep.tooManyAttempts => [
        _outcome(
          'Too many incorrect codes',
          'You entered 3 incorrect codes. Go back to Card Details to start a new setup.',
          icon: Icons.lock_outline_rounded,
          color: colors.statusError,
        ),
      ],
      _WalletStep.ineligible => [
        _outcome(
          'Card not eligible',
          '${widget.card.displayTitle} can’t be added to $walletName.',
          icon: Icons.credit_card_off_outlined,
          color: colors.statusError,
        ),
      ],
      _WalletStep.saveFailed => [
        _outcome(
          'Wallet status couldn’t be saved',
          'Try adding your card again.',
          icon: Icons.error_outline_rounded,
          color: colors.statusError,
        ),
      ],
    };
  }

  Widget? _buildAction() {
    return switch (_step) {
      _WalletStep.summary => AppButton.primary(
        label: switch (_platformWalletName) {
          null => 'Preview wallet setup',
          final name => 'Preview $name setup',
        },
        onPressed: _showTerms,
      ),
      _WalletStep.terms => AppButton.primary(
        label: 'Agree and Continue',
        onPressed: _acceptTerms,
      ),
      _WalletStep.verification => AppButton.primary(
        label: 'Verify Code',
        onPressed: _codeController.text.length == _demoCode.length
            ? _verifyCode
            : null,
      ),
      _WalletStep.adding => null,
      _WalletStep.saveFailed => AppButton.primary(
        label: 'Try Again',
        onPressed: _addCard,
      ),
      _ => AppButton.primary(
        label: _step == _WalletStep.added ? 'Done' : 'Back to Card Details',
        onPressed: () => Navigator.of(context).pop(),
      ),
    };
  }

  Widget _cardSummary() => AppCardTile(
    child: AppListRow(
      title: widget.card.label,
      subtitle: 'Ending in ${widget.card.last4}',
      leadingIcon: Icons.credit_card_outlined,
    ),
  );

  Widget _heading(String text, {TextAlign? align}) => Text(
    text,
    textAlign: align,
    style: AppTypography.headingMedium.copyWith(
      color: context.colors.textPrimary,
    ),
  );

  Widget _description(String text, {TextAlign? align}) => Text(
    text,
    textAlign: align,
    style: AppTypography.bodyMedium.copyWith(
      color: context.colors.textSecondary,
    ),
  );

  Widget _outcome(
    String title,
    String description, {
    IconData? icon,
    Color? color,
  }) {
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          if (icon != null) ...[
            CircleAvatar(
              radius: 32,
              backgroundColor: color!.withValues(alpha: 0.12),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          _heading(title, align: TextAlign.center),
          const SizedBox(height: AppSpacing.xs),
          _description(description, align: TextAlign.center),
        ],
      ),
    );
  }
}
