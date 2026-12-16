import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liveness_flutter/liveness_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wiremit_thb/core/state/app_flow_controller.dart';
import 'package:wiremit_thb/core/state/app_flow_scope.dart';
import 'package:wiremit_thb/features/identity_verification/identity_photo_capture.dart';
import 'package:wiremit_thb/features/identity_verification/identity_verification_screen.dart';
import 'package:wm_core/wm_core.dart';
import 'package:wm_ui/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Requires a successful liveness check for each selfie and a declaration before submission',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final flow = await AppFlowController.create();
      final camera = _TestPhotoCapture();
      late Future<void> Function(LivenessResult) completeLiveness;
      addTearDown(flow.dispose);
      tester.view.physicalSize = const Size(360, 880);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        AppFlowScope(
          controller: flow,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => IdentityVerificationScreen(
                        photoCapture: camera,
                        livenessBuilder: (onResult) {
                          completeLiveness = onResult;
                          return const Text('Camera check in progress');
                        },
                      ),
                    ),
                  ),
                  child: const Text('Open verification'),
                ),
              ),
            ),
          ),
        ),
      );

      await _tap(tester, 'Open verification');
      expect(_continueButton(tester).onPressed, isNull);
      await _tap(tester, 'Document type');
      expect(find.text('Passport'), findsOneWidget);
      expect(find.text('Driver’s license'), findsOneWidget);
      await _tap(tester, 'National ID');
      await _tap(tester, 'Take document photo');
      await _tap(tester, 'Continue');
      expect(find.text('Liveness check'), findsOneWidget);
      expect(_continueButton(tester).onPressed, isNull);
      await _tap(tester, 'Start check');
      expect(_continueButton(tester).onPressed, isNull);
      final failure = _livenessResult(success: false);
      await completeLiveness(failure);
      await tester.pumpAndSettle();
      expect(_continueButton(tester).onPressed, isNull);
      expect(camera.securedSelfies, isEmpty);
      expect(failure.images.single.bytes, [0]);

      await _tap(tester, 'Start check');
      final cancelledAttempt = completeLiveness;
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await cancelledAttempt(_livenessResult(success: true));
      expect(_continueButton(tester).onPressed, isNull);
      expect(camera.securedSelfies, isEmpty);

      await _tap(tester, 'Start check');
      await completeLiveness(
        _livenessResult(success: true, includeImage: false),
      );
      await tester.pumpAndSettle();
      expect(_continueButton(tester).onPressed, isNull);

      await _tap(tester, 'Start check');
      await completeLiveness(_livenessResult(success: true));
      await tester.pumpAndSettle();
      expect(_continueButton(tester).onPressed, isNotNull);
      await _tap(tester, 'Continue');
      expect(find.text('Review and submit'), findsOneWidget);
      expect(find.byType(RawImage), findsNWidgets(2));
      expect(_submitButton(tester).onPressed, isNull);

      final declaration = find.byType(CheckboxListTile);
      await tester.scrollUntilVisible(declaration, 150);
      await tester.pumpAndSettle();
      await tester.tap(declaration);
      await tester.pumpAndSettle();
      expect(_submitButton(tester).onPressed, isNotNull);

      camera.cancelNextCapture = true;
      await _tap(tester, 'Retake document photo', scrollDelta: -150);
      expect(_submitButton(tester).onPressed, isNotNull);
      await _tap(tester, 'Retake document photo');
      expect(_submitButton(tester).onPressed, isNull);
      await _tap(tester, 'Retake selfie', scrollDelta: 150);
      expect(_continueButton(tester).onPressed, isNull);
      await completeLiveness(_livenessResult(success: true));
      await tester.pumpAndSettle();
      await _tap(tester, 'Continue');
      expect(camera.captured, [
        IdentityPhotoKind.document,
        IdentityPhotoKind.document,
      ]);
      expect(camera.securedSelfies, [2, 4]);
      expect(camera.previewedPhotos, containsAll([3, 4]));
      expect(flow.value.identityStatus, IdentityStatus.unverified);

      await tester.scrollUntilVisible(declaration, 150);
      await tester.pumpAndSettle();
      await tester.tap(declaration);
      await tester.pumpAndSettle();
      await _tap(tester, 'Submit');

      expect(find.text('Open verification'), findsOneWidget);
      expect(camera.discarded, isTrue);
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      expect(prefs.getString('app_flow_identity_status'), 'pendingReview');
    },
  );

  test(
    'Camera files are encrypted in memory and the temporary originals removed',
    () async {
      final cache = await Directory.systemTemp.createTemp(
        'wiremit_identity_test_',
      );
      addTearDown(() => cache.delete(recursive: true));
      final file = File('${cache.path}/capture.png');
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
      final picture = recorder.endRecording();
      final image = picture.toImageSync(8, 8);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      final original = png!.buffer.asUint8List(
        png.offsetInBytes,
        png.lengthInBytes,
      );
      await file.writeAsBytes(original);
      final picker = _FileImagePicker(XFile(file.path));
      final capture = IdentityPhotoCapture(picker: picker);
      addTearDown(capture.dispose);

      final photo = await capture.capture(IdentityPhotoKind.selfie);

      expect(picker.source, ImageSource.camera);
      expect(picker.cameraDevice, CameraDevice.front);
      expect(photo!.cipherText, isNot(orderedEquals(original)));
      expect(await file.exists(), isFalse);
      final preview = await capture.preview(photo);
      expect((preview.width, preview.height), (8, 8));
      preview.dispose();
      capture.dispose();
      await expectLater(capture.preview(photo), throwsStateError);
    },
  );
}

LivenessResult _livenessResult({
  required bool success,
  bool includeImage = true,
}) {
  final now = DateTime.now();
  return LivenessResult(
    success: success,
    completedActions: success
        ? [LivenessAction.blink, LivenessAction.lookLeft]
        : [],
    failureReason: success ? null : LivenessFailureReason.actionTimeout,
    images: [
      if (includeImage)
        CapturedImage(
          bytes: Uint8List.fromList([42]),
          action: null,
          timestampMs: 0,
          kind: CaptureKind.reference,
        ),
    ],
    startedAt: now,
    finishedAt: now,
  );
}

FilledButton _continueButton(WidgetTester tester) =>
    tester.widget(find.widgetWithText(FilledButton, 'Continue'));

FilledButton _submitButton(WidgetTester tester) =>
    tester.widget(find.widgetWithText(FilledButton, 'Submit'));

Future<void> _tap(
  WidgetTester tester,
  String label, {
  double? scrollDelta,
}) async {
  final finder = find.text(label);
  if (scrollDelta != null) await tester.scrollUntilVisible(finder, scrollDelta);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _TestPhotoCapture extends IdentityPhotoCapture {
  final captured = <IdentityPhotoKind>[];
  final previewedPhotos = <int>[];
  final securedSelfies = <int>[];
  int _photoNumber = 0;
  bool cancelNextCapture = false;
  bool discarded = false;

  @override
  Future<SecretBox?> capture(IdentityPhotoKind kind) async {
    if (cancelNextCapture) {
      cancelNextCapture = false;
      return null;
    }
    captured.add(kind);
    return SecretBox([++_photoNumber], nonce: const [], mac: Mac.empty);
  }

  @override
  Future<SecretBox?> securePhoto(Uint8List bytes) async {
    expect(bytes, [42]);
    securedSelfies.add(++_photoNumber);
    return SecretBox([_photoNumber], nonce: const [], mac: Mac.empty);
  }

  @override
  Future<ui.Image> preview(SecretBox photo) async {
    previewedPhotos.add(photo.cipherText.single);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(8, 8);
    } finally {
      picture.dispose();
    }
  }

  @override
  void dispose() {
    discarded = true;
    super.dispose();
  }
}

class _FileImagePicker extends ImagePicker {
  _FileImagePicker(this.file);

  final XFile file;
  ImageSource? source;
  CameraDevice? cameraDevice;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    cameraDevice = preferredCameraDevice;
    return file;
  }
}
