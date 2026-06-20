import 'package:flutter/material.dart';

class AnimatedBackground extends StatefulWidget {
  final Widget child;

  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0C0B09), Color(0xFF141210), Color(0xFF1E1B18)]
              : const [Color(0xFFF8F4EA), Color(0xFFF1E8D5), Color(0xFFE8DABD)],
        ),
      ),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => Stack(
              children: [
                _GlowOrb(
                  left: 0.1 + _controller.value * 0.3,
                  top: 0.2 - _controller.value * 0.1,
                  color: isDark
                      ? const Color(0xFFD4A030)
                      : const Color(0xFFB48228),
                ),
                _GlowOrb(
                  left: 0.6 - _controller.value * 0.2,
                  top: 0.7 + _controller.value * 0.15,
                  color: isDark
                      ? const Color(0xFFE8C050)
                      : const Color(0xFF9A6E1E),
                ),
                _GlowOrb(
                  left: 0.8 + _controller.value * 0.1,
                  top: 0.3 + _controller.value * 0.1,
                  color: isDark
                      ? const Color(0xFFD4783A)
                      : const Color(0xFFB48228),
                ),
              ],
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double left;
  final double top;
  final Color color;

  const _GlowOrb({
    required this.left,
    required this.top,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left * MediaQuery.of(context).size.width - 75,
      top: top * MediaQuery.of(context).size.height - 75,
      child: Container(
        width: 150,
        height: 150,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.15),
              color.withValues(alpha: 0.05),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}
