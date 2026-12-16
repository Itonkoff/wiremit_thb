import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wm_core/wm_core.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/platform_info.dart';
import '../../core/state/app_flow_scope.dart';

enum _WalletStep {
  verification,
  adding,
  added,
  tooManyAttempts,
  ineligible,
  saveFailed,
}

class AddToWalletScreen extends StatefulWidget {
  const AddToWalletScreen({
    super.key,
    required this.card,
    this.cardholderName,
    this.maskedPhoneNumber,
  });

  final CardDetails card;
  final String? cardholderName;
  final String? maskedPhoneNumber;

  @override
  State<AddToWalletScreen> createState() => _AddToWalletScreenState();
}

class _AddToWalletScreenState extends State<AddToWalletScreen> {
  static const _demoCode = '123456';
  static const _resendSeconds = 30;
  static const _maxAttempts = 3;

  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();
  late _WalletStep _step;
  Timer? _resendTimer;
  int _secondsUntilResend = _resendSeconds;
  int _wrongAttempts = 0;
  String? _codeError;
  bool _codeResent = false;
  bool _termsAccepted = false;

  bool get _canVerify =>
      _step == _WalletStep.verification &&
      _termsAccepted &&
      _codeController.text.length == _demoCode.length;

  @override
  void initState() {
    super.initState();
    _step = widget.card.walletEligible
        ? _WalletStep.verification
        : _WalletStep.ineligible;
    if (_step == _WalletStep.verification) _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  void _startResendTimer() {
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
    setState(() {
      _codeError = null;
      _codeResent = true;
      _secondsUntilResend = _resendSeconds;
    });
    _startResendTimer();
  }

  Future<void> _verifyCode() async {
    if (!_canVerify) return;

    final code = _codeController.text;
    _codeController.clear();
    if (code == _demoCode) {
      _codeFocusNode.unfocus();
      await _addCard();
      return;
    }

    final attemptsLeft = _maxAttempts - ++_wrongAttempts;
    if (attemptsLeft == 0) {
      _codeFocusNode.unfocus();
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

  Future<void> _showTerms() async {
    _codeFocusNode.unfocus();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Card terms for digital wallets'),
        content: const Text(
          'These are the terms and conditions for adding your card to a digital wallet.',
        ),
        actions: [
          AppButton.text(
            label: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final walletName = PlatformInfo.current.walletName;
    final title = walletName == null ? 'Add to Wallet' : 'Add to $walletName';

    return PopScope<void>(
      canPop: _step != _WalletStep.adding,
      child: Scaffold(
        backgroundColor: colors.surfaceCard,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 22,
                      color: colors.textPrimary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                ..._buildStep(walletName),
                const Spacer(),
                const SizedBox(height: AppSpacing.lg),
                ..._buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep(String? walletName) {
    final colors = context.colors;

    return switch (_step) {
      _WalletStep.verification => [
        _cardSummary(),
        const SizedBox(height: AppSpacing.lg),
        _heading("Confirm it's you"),
        const SizedBox(height: AppSpacing.xxs),
        _description(
          ['Demo code $_demoCode', ?widget.maskedPhoneNumber].join(' · '),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: _VerificationCodeField(
            controller: _codeController,
            focusNode: _codeFocusNode,
            length: _demoCode.length,
            hasError: _codeError != null,
            onChanged: (_) => setState(() => _codeError = null),
            onSubmitted: (_) => _verifyCode(),
          ),
        ),
        if (_codeError case final error?) ...[
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppTypography.caption.copyWith(color: colors.statusError),
            ),
          ),
        ],
        _buildResend(),
        if (_codeResent)
          Semantics(
            liveRegion: true,
            child: _description('Demo code resent.', align: TextAlign.center),
          ),
        const SizedBox(height: AppSpacing.xs),
        _buildTermsAgreement(),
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
          '${widget.card.displayTitle} can’t be added to ${walletName ?? 'your digital wallet'}.',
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

  Widget _buildResend() {
    final colors = context.colors;
    final seconds = _secondsUntilResend.toString().padLeft(2, '0');
    return Center(
      child: TextButton(
        onPressed: _secondsUntilResend == 0 ? _resendCode : null,
        style: TextButton.styleFrom(
          foregroundColor: colors.brandPrimary,
          disabledForegroundColor: colors.textSecondary,
          textStyle: AppTypography.caption,
        ),
        child: Text(
          _secondsUntilResend == 0
              ? 'Resend code'
              : 'Resend code in 0:$seconds',
        ),
      ),
    );
  }

  Widget _buildTermsAgreement() {
    final colors = context.colors;
    final textStyle = AppTypography.caption.copyWith(color: colors.textPrimary);
    return Row(
      children: [
        Semantics(
          label: 'Agree to the card terms for digital wallets',
          child: Checkbox(
            value: _termsAccepted,
            onChanged: (accepted) =>
                setState(() => _termsAccepted = accepted ?? false),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: AppSpacing.xxs,
            children: [
              Text('I agree to the', style: textStyle),
              InkWell(
                onTap: _showTerms,
                child: Text(
                  'card terms for digital wallets',
                  style: textStyle.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildActions() {
    final colors = context.colors;
    final close = Navigator.of(context).pop<void>;
    return switch (_step) {
      _WalletStep.verification => [
        FilledButton(
          onPressed: _canVerify ? _verifyCode : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            backgroundColor: colors.brandPrimary,
            foregroundColor: colors.onBrand,
            disabledBackgroundColor: colors.textPrimary.withValues(alpha: 0.14),
            disabledForegroundColor: colors.textSecondary,
            textStyle: AppTypography.labelMedium,
          ),
          child: const Text('Verify and add card'),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          child: TextButton(
            onPressed: close,
            style: TextButton.styleFrom(
              foregroundColor: colors.textPrimary,
              textStyle: AppTypography.labelMedium.copyWith(
                decoration: TextDecoration.underline,
              ),
            ),
            child: const Text('Cancel'),
          ),
        ),
      ],
      _WalletStep.adding => [],
      _WalletStep.saveFailed => [
        AppButton.primary(label: 'Try Again', onPressed: _addCard),
      ],
      _ => [
        AppButton.primary(
          label: _step == _WalletStep.added ? 'Done' : 'Back to Card Details',
          onPressed: close,
        ),
      ],
    };
  }

  Widget _cardSummary() {
    final colors = context.colors;
    final card = widget.card;
    return AppCardTile(
      padding: EdgeInsets.zero,
      child: ColoredBox(
        color: colors.textSecondary.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.textPrimary,
                  borderRadius: AppRadius.borderSm,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${card.label} ${card.displayTitleCardNumber}',
                      style: AppTypography.labelMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    _description(
                      [
                        ?widget.cardholderName,
                        'Expires ${card.expiry}',
                      ].join(' · '),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String text, {TextAlign? align}) => Text(
    text,
    textAlign: align,
    style: AppTypography.headingMedium.copyWith(
      color: context.colors.brandPrimary,
    ),
  );

  Widget _description(String text, {TextAlign? align}) => Text(
    text,
    textAlign: align,
    style: AppTypography.caption.copyWith(color: context.colors.textSecondary),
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

class _VerificationCodeField extends StatelessWidget {
  const _VerificationCodeField({
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // One editable field accepts typing, paste, and autofill for all six slots.
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final value = controller.value;
              final activeSlot = value.selection.extentOffset.clamp(
                0,
                length - 1,
              );
              return Row(
                spacing: AppSpacing.xs,
                children: [
                  for (var index = 0; index < length; index++)
                    Expanded(
                      child: _buildSlot(
                        colors,
                        digit: index < value.text.length
                            ? value.text[index]
                            : '',
                        focused: focusNode.hasFocus && index == activeSlot,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Positioned.fill(
          child: Semantics(
            label: 'Verification code',
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(length),
              ],
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: const TextStyle(color: Colors.transparent),
              showCursor: false,
              decoration: const InputDecoration(
                border: InputBorder.none,
                filled: false,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlot(
    AppColors colors, {
    required String digit,
    required bool focused,
  }) {
    final borderColor = switch ((hasError, focused, digit.isEmpty)) {
      (true, _, _) => colors.statusError,
      (_, true, _) => colors.brandPrimary,
      (_, _, false) => colors.textPrimary,
      _ => colors.textSecondary.withValues(alpha: 0.36),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        borderRadius: AppRadius.borderSm,
        border: Border.all(
          color: borderColor,
          width: focused || digit.isNotEmpty ? 2 : 1,
        ),
      ),
      child: Text(
        digit,
        style: AppTypography.headingMedium.copyWith(color: colors.textPrimary),
      ),
    );
  }
}
