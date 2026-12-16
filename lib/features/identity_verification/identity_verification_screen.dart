import 'dart:ui' as ui;

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liveness_flutter/liveness_flutter.dart';
import 'package:wm_core/wm_core.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/security/card_security_service.dart';
import '../../core/state/app_flow_scope.dart';
import 'identity_liveness_preview.dart';
import 'identity_photo_capture.dart';

enum _IdentityStep { document, selfie, review }

enum _DocumentType {
  passport('Passport', 'Use the page with your photo and details.'),
  nationalId('National ID', 'Use the front of your national ID.'),
  driversLicense('Driver’s license', 'Use the front of your license.');

  const _DocumentType(this.label, this.instructions);
  final String label;
  final String instructions;
}

class IdentityVerificationScreen extends StatefulWidget {
  const IdentityVerificationScreen({
    super.key,
    this.photoCapture,
    this.livenessBuilder,
  });

  final IdentityPhotoCapture? photoCapture;
  final Widget Function(Future<void> Function(LivenessResult))? livenessBuilder;

  @override
  State<IdentityVerificationScreen> createState() =>
      _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState
    extends State<IdentityVerificationScreen> {
  final _security = CardSecurityService();
  late final _photoCapture = widget.photoCapture ?? IdentityPhotoCapture();
  final _livenessController = LivenessController();
  final _photos = <IdentityPhotoKind, SecretBox>{};
  _IdentityStep _step = _IdentityStep.document;
  _DocumentType? _documentType;
  bool _capturingDocument = false;
  Object? _livenessAttempt;
  bool _declared = false;
  bool _submitting = false;
  String? _error;

  bool get _busy =>
      _capturingDocument || _livenessAttempt != null || _submitting;
  bool get _canCapture =>
      widget.photoCapture != null || IdentityPhotoCapture.isSupported;
  bool get _canCheckLiveness =>
      widget.livenessBuilder != null || IdentityPhotoCapture.isSupported;
  bool get _canSubmit =>
      !_busy && _declared && _photos.length == IdentityPhotoKind.values.length;

  @override
  void initState() {
    super.initState();
    _security.setScreenSecurityEnabled(true);
  }

  @override
  void dispose() {
    _photos.clear();
    _photoCapture.dispose();
    _livenessController.dispose();
    _security.setScreenSecurityEnabled(false);
    super.dispose();
  }

  void _selectDocument(_DocumentType? type) {
    if (type == _documentType) return;
    setState(() {
      _documentType = type;
      _photos.remove(IdentityPhotoKind.document);
      _declared = false;
      _error = null;
    });
  }

  Future<void> _takeDocumentPhoto() async {
    if (_busy) return;
    setState(() {
      _capturingDocument = true;
      _error = null;
    });

    try {
      final photo = await _photoCapture.capture(IdentityPhotoKind.document);
      if (!mounted || photo == null) return;
      setState(() {
        _photos[IdentityPhotoKind.document] = photo;
        _declared = false;
      });
    } on PlatformException catch (error) {
      _showError(switch (error.code) {
        'camera_access_denied' || 'camera_access_restricted' =>
          'Allow camera access in your phone settings, then try again.',
        'no_available_camera' ||
        'camera_unavailable' => 'A camera is unavailable on this device.',
        _ => 'The camera couldn’t take a photo. Try again.',
      });
    } on Exception {
      _showError('The photo couldn’t be secured. Take it again.');
    } finally {
      if (mounted) setState(() => _capturingDocument = false);
    }
  }

  void _startLiveness() {
    if (_busy || !_canCheckLiveness) return;
    setState(() {
      _step = _IdentityStep.selfie;
      _livenessAttempt = Object();
      _photos.remove(IdentityPhotoKind.selfie);
      _declared = false;
      _error = null;
    });
  }

  Future<void> _completeLiveness(Object attempt, LivenessResult result) async {
    bool isCurrentAttempt() => mounted && identical(_livenessAttempt, attempt);

    try {
      if (!isCurrentAttempt()) return;
      if (!result.success) {
        if (result.failureReason != LivenessFailureReason.cancelled ||
            result.metadata['cancelledBy'] == 'lifecycle') {
          _showError(const LivenessStrings().failureFor(result.failureReason));
        }
        return;
      }

      final images = result.images.where((image) => image.bytes.isNotEmpty);
      final selfie =
          images
              .where((image) => image.kind == CaptureKind.reference)
              .firstOrNull ??
          images.firstOrNull;
      if (selfie == null) {
        _showError('The check didn’t capture a selfie. Try again.');
        return;
      }

      final photo = await _photoCapture.securePhoto(selfie.bytes);
      if (!isCurrentAttempt()) return;
      if (photo == null) {
        _showError('The selfie couldn’t be secured. Try again.');
        return;
      }
      setState(() => _photos[IdentityPhotoKind.selfie] = photo);
    } catch (_) {
      if (isCurrentAttempt()) {
        _showError('The selfie couldn’t be secured. Try again.');
      }
    } finally {
      for (final image in result.images) {
        image.bytes.fillRange(0, image.bytes.length, 0);
      }
      if (isCurrentAttempt()) setState(() => _livenessAttempt = null);
    }
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  void _goTo(_IdentityStep step) {
    setState(() {
      _step = step;
      _error = null;
    });
  }

  void _goBack(bool didPop, void result) {
    if (didPop) return;
    if (_livenessAttempt != null) {
      _livenessController.cancel();
      setState(() => _livenessAttempt = null);
      return;
    }
    if (_busy) return;
    switch (_step) {
      case _IdentityStep.review:
        _goTo(_IdentityStep.selfie);
      case _IdentityStep.selfie:
        _goTo(_IdentityStep.document);
      case _IdentityStep.document:
        break;
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final flow = context.flowController;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await flow.setIdentityStatus(IdentityStatus.pendingReview);
      if (!mounted) return;
      _photoCapture.dispose();
      setState(_photos.clear);
      Navigator.of(context).pop();
    } on Exception {
      _showError('Your submission couldn’t be saved. Try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return PopScope<void>(
      canPop: _step == _IdentityStep.document && !_busy,
      onPopInvokedWithResult: _goBack,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Verify Identity', style: AppTypography.titleMedium),
          backgroundColor: colors.surfaceBackground,
          automaticallyImplyLeading: false,
          leading: _busy && _livenessAttempt == null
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
                        AppStepIndicator(
                          totalSteps: _IdentityStep.values.length,
                          currentStep: _step.index + 1,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        ..._buildStep(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: AppSpacing.pagePadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error case final error?) ...[
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: AppTypography.bodyMedium.copyWith(
                                color: colors.statusError,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        _buildContinueButton(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep() {
    return switch (_step) {
      _IdentityStep.document => [
        _heading('Document'),
        _body('Choose your document type, then take a photo of it.'),
        const SizedBox(height: AppSpacing.sm),
        if (_documentType case final type?) _body(type.instructions),
        _body(
          'Keep all four corners visible. Make sure the text is sharp and there’s no glare.',
        ),
        const SizedBox(height: AppSpacing.lg),
        DropdownButtonFormField<_DocumentType>(
          initialValue: _documentType,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Document type',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final type in _DocumentType.values)
              DropdownMenuItem(value: type, child: Text(type.label)),
          ],
          onChanged: _busy ? null : _selectDocument,
        ),
        const SizedBox(height: AppSpacing.lg),
        _photoTile(IdentityPhotoKind.document, 'Document photo'),
      ],
      _IdentityStep.selfie => [
        _heading('Liveness check'),
        const SizedBox(height: AppSpacing.sm),
        _body('Follow the prompts with your face inside the oval.'),
        const SizedBox(height: AppSpacing.lg),
        ..._buildLiveness(),
      ],
      _IdentityStep.review => [
        _heading('Review and submit'),
        _body('Check that both photos are clear. Retake either one if needed.'),
        const SizedBox(height: AppSpacing.lg),
        _photoTile(IdentityPhotoKind.document, _documentType!.label),
        const SizedBox(height: AppSpacing.md),
        _photoTile(IdentityPhotoKind.selfie, 'Selfie'),
        const SizedBox(height: AppSpacing.lg),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'I confirm that the information I provided is true and accurate.',
          ),
          value: _declared,
          onChanged: _busy
              ? null
              : (value) => setState(() => _declared = value ?? false),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCardTile(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                color: context.colors.brandPrimary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _body(
                  'Photos are encrypted on this phone after capture and deleted from Wiremit after submission.',
                ),
              ),
            ],
          ),
        ),
      ],
    };
  }

  List<Widget> _buildLiveness() {
    if (_livenessAttempt case final attempt?) {
      Future<void> onResult(LivenessResult result) =>
          _completeLiveness(attempt, result);
      return [
        widget.livenessBuilder?.call(onResult) ??
            IdentityLivenessPreview(
              key: ObjectKey(attempt),
              controller: _livenessController,
              onResult: onResult,
            ),
      ];
    }

    final photo = _photos[IdentityPhotoKind.selfie];
    return [
      IdentityLivenessPreview(
        selfie: photo == null
            ? null
            : _PhotoPreview(
                key: ValueKey(photo),
                load: () => _photoCapture.preview(photo),
                label: 'Selfie',
                fit: BoxFit.cover,
              ),
      ),
      const SizedBox(height: AppSpacing.md),
      if (photo != null) ...[
        Semantics(
          liveRegion: true,
          child: Center(child: _body('Liveness check passed.')),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (_canCheckLiveness)
        AppButton.secondary(
          label: photo == null ? 'Start check' : 'Retake selfie',
          onPressed: _busy ? null : _startLiveness,
        )
      else
        _body('Liveness checks are available in the Android and iOS apps.'),
    ];
  }

  Widget _buildContinueButton() {
    return switch (_step) {
      _IdentityStep.document => AppButton.primary(
        label: 'Continue',
        onPressed: !_busy && _photos.containsKey(IdentityPhotoKind.document)
            ? () => _goTo(_IdentityStep.selfie)
            : null,
      ),
      _IdentityStep.selfie => AppButton.primary(
        label: 'Continue',
        onPressed: !_busy && _photos.containsKey(IdentityPhotoKind.selfie)
            ? () => _goTo(_IdentityStep.review)
            : null,
      ),
      _IdentityStep.review => AppButton.primary(
        label: 'Submit',
        isLoading: _submitting,
        onPressed: _canSubmit ? _submit : null,
      ),
    };
  }

  Widget _photoTile(IdentityPhotoKind kind, String label) {
    final colors = context.colors;
    final photo = _photos[kind];
    final isDocument = kind == IdentityPhotoKind.document;
    final captureLabel = switch ((isDocument, photo != null)) {
      (true, false) => 'Take document photo',
      (true, true) => 'Retake document photo',
      (false, false) => 'Take selfie',
      (false, true) => 'Retake selfie',
    };
    return AppCardTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (photo == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Icon(
                isDocument ? Icons.badge_outlined : Icons.face_outlined,
                size: 40,
                color: colors.brandPrimary,
              ),
            )
          else
            SizedBox(
              height: 160,
              child: _PhotoPreview(
                key: ValueKey(photo),
                load: () => _photoCapture.preview(photo),
                label: label,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: captureLabel,
            icon: Icons.photo_camera_outlined,
            isLoading: isDocument && _capturingDocument,
            onPressed: isDocument
                ? (_canCapture && !_busy && _documentType != null
                      ? _takeDocumentPhoto
                      : null)
                : (_canCheckLiveness && !_busy ? _startLiveness : null),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Text(
    text,
    style: AppTypography.headingMedium.copyWith(
      color: context.colors.textPrimary,
    ),
  );

  Widget _body(String text) => Text(
    text,
    style: AppTypography.labelSmall.copyWith(
      color: context.colors.textSecondary,
    ),
  );
}

class _PhotoPreview extends StatefulWidget {
  const _PhotoPreview({
    super.key,
    required this.load,
    required this.label,
    this.fit = BoxFit.contain,
  });

  final Future<ui.Image> Function() load;
  final String label;
  final BoxFit fit;

  @override
  State<_PhotoPreview> createState() => _PhotoPreviewState();
}

class _PhotoPreviewState extends State<_PhotoPreview> {
  ui.Image? _image;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final image = await widget.load();
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _image = image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child: Text('Preview unavailable. Retake this photo.'),
      );
    }
    if (_image == null) return const Center(child: CircularProgressIndicator());
    return Semantics(
      image: true,
      label: widget.label,
      child: RawImage(image: _image, fit: widget.fit),
    );
  }
}
