import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// ويدجت شيمر (Shimmer) متحرك ذاتياً بدون حزم خارجية
class ShimmerLoading extends StatefulWidget {
  const ShimmerLoading({super.key, required this.child});
  final Widget child;

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: const Alignment(-1.0, -0.3),
              end: const Alignment(1.0, 0.3),
              stops: [
                (_controller.value - 0.3).clamp(0.0, 1.0),
                _controller.value.clamp(0.0, 1.0),
                (_controller.value + 0.3).clamp(0.0, 1.0),
              ],
              colors: [
                AppColors.border.withValues(alpha: 0.6),
                AppColors.white.withValues(alpha: 0.9),
                AppColors.border.withValues(alpha: 0.6),
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// صندوق سكيلتون رمادي
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });

  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.borderWarm,
        borderRadius: borderRadius ?? BorderRadius.circular(AppRadius.sm),
      ),
    );
  }
}

/// بطاقة سكيلتون تُحاكي شكل كرت الطلب
class SkeletonOrderCard extends StatelessWidget {
  const SkeletonOrderCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(
                      width: 110,
                      height: 16,
                      borderRadius: BorderRadius.circular(6)),
                  const SizedBox(height: 6),
                  SkeletonBox(
                      width: 80,
                      height: 12,
                      borderRadius: BorderRadius.circular(6)),
                ],
              ),
              SkeletonBox(
                  width: 70,
                  height: 26,
                  borderRadius: BorderRadius.circular(14)),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Row(
            children: [
              SkeletonBox(
                  width: 90,
                  height: 20,
                  borderRadius: BorderRadius.circular(8)),
              const SizedBox(width: 10),
              SkeletonBox(
                  width: 60,
                  height: 20,
                  borderRadius: BorderRadius.circular(8)),
              const SizedBox(width: 10),
              SkeletonBox(
                  width: 70,
                  height: 20,
                  borderRadius: BorderRadius.circular(8)),
            ],
          ),
          const SizedBox(height: 16),
          SkeletonBox(height: 40, borderRadius: BorderRadius.circular(12)),
        ],
      ),
    );
  }
}

/// قائمة بطاقات سكيلتون مع تأثير الشيمر
class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.itemCount = 3});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => const SkeletonOrderCard(),
      ),
    );
  }
}

/// سكيلتون لتفاصيل الطلب
class OrderDetailsSkeleton extends StatelessWidget {
  const OrderDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(
                height: 55, borderRadius: BorderRadius.circular(AppRadius.md)),
            const SizedBox(height: AppSpacing.md),
            SkeletonBox(
                height: 80, borderRadius: BorderRadius.circular(AppRadius.md)),
            const SizedBox(height: AppSpacing.lg),
            SkeletonBox(
                width: 140, height: 18, borderRadius: BorderRadius.circular(6)),
            const SizedBox(height: AppSpacing.sm),
            SkeletonBox(
                height: 120, borderRadius: BorderRadius.circular(AppRadius.md)),
            const SizedBox(height: AppSpacing.md),
            SkeletonBox(
                width: 120, height: 18, borderRadius: BorderRadius.circular(6)),
            const SizedBox(height: AppSpacing.sm),
            SkeletonBox(
                height: 140, borderRadius: BorderRadius.circular(AppRadius.md)),
          ],
        ),
      ),
    );
  }
}
