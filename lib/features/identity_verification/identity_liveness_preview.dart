import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liveness_flutter/liveness_flutter.dart';
import 'package:wm_ui/wm_ui.dart';

class IdentityLivenessPreview extends StatelessWidget {
  const IdentityLivenessPreview({
    super.key,
    this.controller,
    this.onResult,
    this.selfie,
  });

  final LivenessController? controller;
  final Future<void> Function(LivenessResult)? onResult;
  final Widget? selfie;

  static const _ovalAreaHeight = 240.0;
  static const _progressColor = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    final checkFinished = onResult;
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final track = dark ? colors.textSecondary : const Color(0xFFC8C8C8);
    final placeholder = dark ? colors.surfaceCard : const Color(0xFFEBEBEB);

    return SizedBox(
      width: double.infinity,
      height: checkFinished == null
          ? _ovalAreaHeight
          : _ovalAreaHeight + MediaQuery.textScalerOf(context).scale(126),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final width = math.min(176.0, size.width * 0.8);
          final oval = Rect.fromCenter(
            center: Offset(size.width / 2, _ovalAreaHeight / 2),
            width: width,
            height: width * 1.27,
          );

          if (checkFinished == null) {
            return CustomPaint(
              foregroundPainter: _LivenessRingPainter(
                oval: oval,
                track: track,
                progressColor: _progressColor,
                progress: selfie == null ? 0 : 1,
              ),
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: oval,
                    child: ClipOval(
                      child: ColoredBox(
                        color: placeholder,
                        child:
                            selfie ??
                            Center(
                              child: Text(
                                'Front camera',
                                style: AppTypography.labelSmall.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return LivenessDetector(
            controller: controller,
            config: const LivenessConfig(
              actions: [LivenessAction.blink, LivenessAction.lookLeft],
              shuffleActions: true,
              capture: {CaptureType.images},
              boostScreenBrightness: false,
            ),
            targetRegion: Rect.fromLTRB(
              oval.left / size.width,
              oval.top / size.height,
              oval.right / size.width,
              oval.bottom / size.height,
            ),
            theme: LivenessTheme(
              instructionStyle: AppTypography.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
              hintStyle: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
              counterStyle: AppTypography.labelSmall.copyWith(
                color: colors.textSecondary,
              ),
              failureColor: colors.statusError,
              resultHoldDuration: Duration.zero,
            ),
            showCloseButton: false,
            instructionAlignment: Alignment.bottomCenter,
            overlayBuilder: (context, state) => CustomPaint(
              painter: _LivenessRingPainter(
                oval: oval,
                track: track,
                progressColor: _progressColor,
                progress: state.overallProgress,
                scrim: Theme.of(context).scaffoldBackgroundColor,
                fill: state.phase == LivenessPhase.initializing
                    ? placeholder
                    : null,
              ),
            ),
            onResult: checkFinished,
          );
        },
      ),
    );
  }
}

class _LivenessRingPainter extends CustomPainter {
  const _LivenessRingPainter({
    required this.oval,
    required this.track,
    required this.progressColor,
    required this.progress,
    this.scrim,
    this.fill,
  });

  final Rect oval;
  final Color track;
  final Color progressColor;
  final double progress;
  final Color? scrim;
  final Color? fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (scrim case final color?) {
      final outside = Path()
        ..addRect(Offset.zero & size)
        ..addOval(oval)
        ..fillType = PathFillType.evenOdd;
      canvas.drawPath(outside, Paint()..color = color);
    }
    if (fill case final color?) {
      canvas.drawOval(oval, Paint()..color = color);
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawOval(oval, stroke);
    if (progress >= 1) {
      canvas.drawOval(oval, stroke..color = progressColor);
    } else if (progress > 0) {
      canvas.drawArc(
        oval,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        stroke..color = progressColor,
      );
    }
  }

  @override
  bool shouldRepaint(_LivenessRingPainter oldDelegate) =>
      oval != oldDelegate.oval ||
      track != oldDelegate.track ||
      progressColor != oldDelegate.progressColor ||
      progress != oldDelegate.progress ||
      scrim != oldDelegate.scrim ||
      fill != oldDelegate.fill;
}
