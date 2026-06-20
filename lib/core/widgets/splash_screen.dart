import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import 'animated_background.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textPrimary = isDark ? AppColors.darkText : AppColors.lightText;

    return Scaffold(
      body: AnimatedBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/2.png',
                  width: 104,
                  height: 104,
                  fit: BoxFit.cover,
                ),
              )
                  .animate()
                  .scale(
                    duration: 900.ms,
                    curve: Curves.elasticOut,
                    begin: const Offset(0.6, 0.6),
                  )
                  .fadeIn(duration: 450.ms),

              const SizedBox(height: 44),

              Text(
                'Smart Parking',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 28,
                  letterSpacing: 0.5,
                  color: textPrimary,
                ),
              )
                  .animate(delay: 200.ms)
                  .fadeIn(duration: 600.ms)
                  .slideY(begin: 0.1, duration: 500.ms, curve: Curves.easeOut),

              const SizedBox(height: 8),

              Text(
                'KNOW YOUR SPOT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4.5,
                  color: accent,
                ),
              )
                  .animate(delay: 320.ms)
                  .fadeIn(duration: 500.ms)
                  .slideY(begin: 0.1, duration: 400.ms, curve: Curves.easeOut),

              const SizedBox(height: 84),

              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                  strokeWidth: 2.5,
                  strokeCap: StrokeCap.round,
                ),
              )
                  .animate(delay: 450.ms)
                  .fadeIn(duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}
