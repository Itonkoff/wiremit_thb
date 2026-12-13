import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

class DashboardSkeleton extends StatefulWidget {
  const DashboardSkeleton({super.key});

  @override
  State<DashboardSkeleton> createState() => _DashboardSkeletonState();
}

class _DashboardSkeletonState extends State<DashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final boneColor = colors.textSecondary.withValues(
          alpha: 0.08 + (_pulseController.value * 0.08),
        );

        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: AppSpacing.pagePadding,
          children: [
            // Balance & Wiremit Card Skeleton
            AppCardTile(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Bone(width: 110, height: 14, color: boneColor),
                      _Bone(
                        width: 32,
                        height: 32,
                        color: boneColor,
                        isCircle: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _Bone(width: 190, height: 32, color: boneColor),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Bone(width: 165, height: 14, color: boneColor),
                      _Bone(width: 65, height: 14, color: boneColor),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Section Title Skeleton
            _Bone(width: 140, height: 20, color: boneColor),
            const SizedBox(height: AppSpacing.md),

            // Activity Rows Skeleton
            AppCardTile(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: List.generate(6, (index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                      horizontal: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        _Bone(width: 40, height: 40, color: boneColor),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Bone(width: 140, height: 14, color: boneColor),
                              const SizedBox(height: 6),
                              _Bone(width: 90, height: 12, color: boneColor),
                            ],
                          ),
                        ),
                        _Bone(width: 64, height: 16, color: boneColor),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Bone extends StatelessWidget {
  final double width;
  final double height;
  final Color color;
  final bool isCircle;

  const _Bone({
    required this.width,
    required this.height,
    required this.color,
    this.isCircle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : AppRadius.borderSm,
      ),
    );
  }
}
