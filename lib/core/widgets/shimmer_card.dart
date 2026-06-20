import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A shimmer/skeleton loading placeholder widget.
/// Animates a shine effect from left to right.
class ShimmerCard extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const ShimmerCard({
    super.key,
    this.width,
    this.height = 80,
    this.borderRadius = 14,
    this.margin,
  });

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _animation = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? AppColors.darkBg3 : AppColors.lightBg3;
    final highlightColor = isDark
        ? AppColors.darkText3.withValues(alpha: 0.3)
        : AppColors.lightBg.withValues(alpha: 0.9);

    return Container(
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.5, 1.0],
                  colors: [baseColor, highlightColor, baseColor],
                  transform: _SlidingGradientTransform(_animation.value),
                ).createShader(bounds);
              },
              child: Container(color: baseColor),
            ),
          );
        },
      ),
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;
  const _SlidingGradientTransform(this.slidePercent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * slidePercent,
      0.0,
      0.0,
    );
  }
}

/// Pre-built shimmer list skeleton
class ShimmerList extends StatelessWidget {
  final int count;
  final double itemHeight;
  final double borderRadius;

  const ShimmerList({
    super.key,
    this.count = 4,
    this.itemHeight = 90,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => ShimmerCard(
        height: itemHeight,
        borderRadius: borderRadius,
        width: double.infinity,
      ),
    );
  }
}

/// Shimmer for dashboard KPI grid
class ShimmerGrid extends StatelessWidget {
  final int crossAxisCount;
  final int count;

  const ShimmerGrid({
    super.key,
    this.crossAxisCount = 2,
    this.count = 4,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.5,
      children: List.generate(
        count,
        (_) => const ShimmerCard(height: double.infinity, borderRadius: 16),
      ),
    );
  }
}
