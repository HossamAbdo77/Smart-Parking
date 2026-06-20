import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/shared_preferences_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  static const _items = <_OnboardingItem>[
    _OnboardingItem(
      titleAr: 'مواقف الجامعة الذكية',
      titleEn: 'Smart University Parking',
      descAr: 'احجز موقفك في ثواني مع حالة توفر فورية وبدون انتظار.',
      descEn: 'Reserve your spot instantly with live availability.',
      icon: Icons.local_parking_rounded,
    ),
    _OnboardingItem(
      titleAr: 'تتبع لحظي للأماكن',
      titleEn: 'Real-time Spot Tracking',
      descAr: 'تابع الأماكن المتاحة لحظة بلحظة بدون تحديث يدوي — اعرف مكانك قبل ما توصل.',
      descEn: 'See free parking spots in real-time with no manual refresh needed.',
      icon: Icons.radar_rounded,
    ),
    _OnboardingItem(
      titleAr: 'حجز سريع وآمن',
      titleEn: 'Fast & Secure Booking',
      descAr: 'تأكيد فوري مع تنبيهات قبل انتهاء الحجز. اشتراك Pro يمنحك 30 ساعة مجانية شهرياً.',
      descEn: 'Book safely with instant confirmation and expiry reminders. Pro plan gives 30 free hours monthly.',
      icon: Icons.verified_user_rounded,
    ),
  ];

  Future<void> _finish() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.prefOnboardingDoneKey, true);
    if (!mounted) return;
    context.go('/login');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isAr = lang == AppLanguage.ar;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [AppColors.darkBg, AppColors.darkBg2, AppColors.darkBg3]
                : [AppColors.lightBg, AppColors.lightBg2, AppColors.lightBg3],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: _finish,
                      child: Text(
                        t(language: lang, ar: 'تخطي', en: 'Skip'),
                        style: TextStyle(color: mutedColor, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(
                            'assets/images/2.png',
                            width: 20, height: 20,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'KYS',
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            ref.read(languageProvider.notifier).state =
                                isAr ? AppLanguage.en : AppLanguage.ar;
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              isAr ? 'EN' : 'AR',
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Pages ───────────────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _items.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, i) {
                    final item = _items[i];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Animated icon container
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOut,
                            width: _index == i ? 200 : 160,
                            height: _index == i ? 200 : 160,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Outer glow
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 400),
                                  width: _index == i ? 200 : 150,
                                  height: _index == i ? 200 : 150,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        accentColor.withValues(alpha: _index == i ? 0.25 : 0.1),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                // Icon box
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 400),
                                  curve: Curves.easeOut,
                                  width: _index == i ? 110 : 90,
                                  height: _index == i ? 110 : 90,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(_index == i ? 28 : 22),
                                    gradient: LinearGradient(
                                      colors: [accentColor, isDark ? AppColors.darkAccentD : AppColors.lightAccentD],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accentColor.withValues(alpha: _index == i ? 0.4 : 0.2),
                                        blurRadius: _index == i ? 30 : 15,
                                        spreadRadius: _index == i ? 6 : 0,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 400),
                                    padding: const EdgeInsets.all(22),
                                    child: Icon(
                                      item.icon,
                                      size: _index == i ? 52 : 40,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 36),

                          Text(
                            isAr ? item.titleAr : item.titleEn,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: textColor,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 14),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              isAr ? item.descAr : item.descEn,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: mutedColor,
                                height: 1.6,
                                fontSize: 15,
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),

                          // Progress dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_items.length, (j) {
                              final active = _index == j;
                              final done = _index > j;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOut,
                                width: active ? 32 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  gradient: active
                                      ? LinearGradient(
                                          colors: [accentColor, isDark ? AppColors.darkAccent2 : AppColors.lightAccentD],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        )
                                      : null,
                                  color: active || done
                                      ? null
                                      : (isDark ? AppColors.darkText3 : AppColors.lightText3),
                                  borderRadius: BorderRadius.circular(40),
                                  boxShadow: active
                                      ? [
                                          BoxShadow(
                                            color: accentColor.withValues(alpha: 0.2),
                                            blurRadius: 6,
                                          ),
                                        ]
                                      : null,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // ── Bottom Button ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [accentColor, isDark ? AppColors.darkAccent2 : AppColors.lightAccentD],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: MaterialButton(
                          onPressed: () async {
                            if (_index == _items.length - 1) {
                              await _finish();
                              return;
                            }
                            _controller.nextPage(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOutCubic,
                            );
                          },
                          height: 54,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _index == _items.length - 1
                                ? t(language: lang, ar: 'ابدأ الآن 🚀', en: 'Get Started 🚀')
                                : t(language: lang, ar: 'التالي ←', en: 'Next →'),
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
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
}

class _OnboardingItem {
  const _OnboardingItem({
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.icon,
  });

  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final IconData icon;
}
