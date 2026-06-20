import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _carController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _carController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _carController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  List<Widget> _buildFeatures(AppLanguage lang, bool isDark) {
    final features = [
      (Icons.flash_on_rounded,
        t(language: lang, ar: 'حجز فوري', en: 'Instant Booking'),
        t(language: lang, ar: 'احجز موقفك في ثوانٍ مع تحديث فوري للحالة.', en: 'Book your spot in seconds with real-time updates.')),
      (Icons.radar_rounded,
        t(language: lang, ar: 'تتبع لحظي', en: 'Real-time Tracking'),
        t(language: lang, ar: 'شوف الأماكن المتاحة لحظة بلحظة.', en: 'See available spots in real-time.')),
      (Icons.verified_user_rounded,
        t(language: lang, ar: 'حجز آمن', en: 'Secure Booking'),
        t(language: lang, ar: 'تأكيد فوري وتنبيهات قبل انتهاء الحجز.', en: 'Instant confirmation with expiry alerts.')),
      (Icons.star_rounded,
        t(language: lang, ar: 'اشتراك Pro', en: 'Pro Subscription'),
        t(language: lang, ar: 'احجز مجاناً حتى 30 ساعة كل شهر.', en: 'Book free up to 30 hours every month.')),
    ];

    return features.asMap().entries.map((e) {
      final i = e.key;
      final feat = e.value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkBg3 : AppColors.lightCard),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(feat.$1,
                  color: isDark ? AppColors.darkAccent : AppColors.lightAccent,
                  size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(feat.$2,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      )),
                    const SizedBox(height: 2),
                    Text(feat.$3,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                      )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ).animate(delay: (600 + i * 100).ms).fadeIn(duration: 400.ms).slideX(
        begin: 0.05, duration: 400.ms, curve: Curves.easeOut
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final mode = ref.watch(themeModeProvider);
    final isDark = mode == ThemeMode.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppColors.darkBg, AppColors.darkBg2, AppColors.darkBg3]
                : [AppColors.lightBg, AppColors.lightBg2, AppColors.lightBg3],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header ────────────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.darkAccent, AppColors.darkAccentD],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkAccent.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.local_parking, color: Colors.black, size: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Know Your Spot',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          _HeaderIconButton(
                            icon: lang == AppLanguage.ar ? 'EN' : 'AR',
                            onTap: () {
                              ref.read(languageProvider.notifier).state =
                                  lang == AppLanguage.ar ? AppLanguage.en : AppLanguage.ar;
                            },
                          ),
                          Container(width: 1, height: 20,
                            color: (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.3)),
                          _HeaderIconButton(
                            icon: mode == ThemeMode.dark ? '☀️' : '🌙',
                            onTap: () {
                              ref.read(themeModeProvider.notifier).state =
                                  mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1, curve: Curves.easeOut),

                const SizedBox(height: 40),

                // ── Hero Section ───────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              AppColors.darkAccent.withValues(alpha: 0.08),
                              AppColors.darkBg3,
                            ]
                          : [
                              AppColors.lightAccent.withValues(alpha: 0.06),
                              AppColors.lightCard,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        t(
                          language: lang,
                          ar: 'مواقف ذكية\nلحياة أسهل',
                          en: 'Smart Parking\nFor a Simpler Life',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                          color: isDark ? AppColors.darkText : AppColors.lightText,
                        ),
                      ).animate(delay: 200.ms).fadeIn(duration: 600.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                      const SizedBox(height: 16),

                      Text(
                        t(
                          language: lang,
                          ar: 'احجز موقف سيارتك بسهولة مع نظام المواقف الذكي. لا مزيد من الدوران — اعرف مكانك واحجزه من هاتفك.',
                          en: 'Reserve your parking spot easily with our smart system. No more circling — know your spot and book it from your phone.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                          height: 1.6,
                        ),
                      ).animate(delay: 350.ms).fadeIn(duration: 600.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                      const SizedBox(height: 32),

                      // Animated car illustration
                      Center(
                        child: AnimatedBuilder(
                          animation: _carController,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset((_carController.value - 0.5) * 100, 0),
                              child: child,
                            );
                          },
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Container(
                                width: 100 + _pulseController.value * 20,
                                height: 100 + _pulseController.value * 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.06 + _pulseController.value * 0.06),
                                ),
                                child: child,
                              );
                            },
                            child: const Icon(
                              Icons.directions_car_filled_rounded,
                              size: 64,
                              color: AppColors.darkAccent,
                            ),
                          ),
                        ),
                      ).animate(delay: 500.ms).fadeIn(duration: 600.ms).scale(begin: const Offset(0.8, 0.8), curve: Curves.elasticOut),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ── Features Grid ──────────────────────────────────────────
                Text(
                  t(language: lang, ar: 'مميزات التطبيق', en: 'App Features'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ).animate(delay: 500.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                const SizedBox(height: 14),

                ..._buildFeatures(lang, isDark),

                const SizedBox(height: 24),

                // ── How It Works ────────────────────────────────────────────
                Text(
                  t(language: lang, ar: '🅿️ كيف يعمل', en: '🅿️ How It Works'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ).animate(delay: 600.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOut),
                const SizedBox(height: 14),
                ...[
                  (Icons.person_add_alt_1_rounded,
                    t(language: lang, ar: '1. إنشاء حساب', en: '1. Create Account'),
                    t(language: lang, ar: 'سجل ببياناتك واختر فئتك (طالب / موظف / زائر).', en: 'Register and choose your category.')),
                  (Icons.map_rounded,
                    t(language: lang, ar: '2. اختر مكانك', en: '2. Pick Your Spot'),
                    t(language: lang, ar: 'شوف خريطة المواقف الفورية واختار الموطن اللي يناسبك.', en: 'Browse the live map and pick your preferred spot.')),
                  (Icons.directions_car_filled_rounded,
                    t(language: lang, ar: '3. احجز واستمتع', en: '3. Book & Park'),
                    t(language: lang, ar: 'تأكيد فوري، اشعارات قبل انتهاء الوقت، ودفع مرن.', en: 'Instant confirmation, expiry alerts, flexible payment.')),
                ].asMap().entries.map((e) {
                  final i = e.key;
                  final step = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.darkBg3 : AppColors.lightCard),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.08)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(
                            color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(step.$1, color: isDark ? AppColors.darkAccent : AppColors.lightAccent, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(step.$2, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(step.$3, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: isDark ? AppColors.darkText2 : AppColors.lightText2)),
                        ])),
                      ]),
                    ),
                  ).animate(delay: (700 + i * 100).ms).fadeIn(duration: 400.ms).slideX(begin: 0.05, duration: 400.ms, curve: Curves.easeOut);
                }),

                const SizedBox(height: 24),

                // ── Pricing Section ──────────────────────────────────────────
                Text(
                  t(language: lang, ar: '💰 الخطط والأسعار', en: '💰 Pricing Plans'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ).animate(delay: 1000.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, curve: Curves.easeOut),
                const SizedBox(height: 14),

                // Basic plan
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.darkBg3 : AppColors.lightCard),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.12)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t(language: lang, ar: 'أساسي', en: 'Basic'),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text('10 EGP / ${t(language: lang, ar: 'ساعة', en: 'hr')}',
                          style: TextStyle(color: isDark ? AppColors.darkAccent : AppColors.lightAccent, fontWeight: FontWeight.w900, fontSize: 18)),
                      ]),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.darkAccent : AppColors.lightAccent).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(t(language: lang, ar: 'الافتراضي', en: 'Default'),
                          style: TextStyle(color: isDark ? AppColors.darkAccent : AppColors.lightAccent, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(t(language: lang, ar: 'ادفع حسب الاستخدام. مناسب للحجوزات الفردية.', en: 'Pay per use. Great for occasional parking.'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: isDark ? AppColors.darkText2 : AppColors.lightText2)),
                  ]),
                ).animate(delay: 1050.ms).fadeIn(duration: 400.ms).slideY(begin: 0.08, curve: Curves.easeOut),

                const SizedBox(height: 10),

                // Pro plan
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.yellow.withValues(alpha: 0.06), Colors.transparent],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.yellow.withValues(alpha: 0.35), width: 2),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(t(language: lang, ar: 'برو 🔥', en: 'Pro 🔥'),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.yellow.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('BEST VALUE',
                              style: TextStyle(color: AppColors.yellow, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        Text('150 EGP / ${t(language: lang, ar: 'شهر', en: 'month')}',
                          style: const TextStyle(color: AppColors.yellow, fontWeight: FontWeight.w900, fontSize: 18)),
                      ]),
                    ]),
                    const SizedBox(height: 10),
                    Text('✅ ${t(language: lang, ar: 'حتى 30 ساعة مجانية شهرياً', en: 'Up to 30 free hours/month')}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.6)),
                    Text('⚡ ${t(language: lang, ar: 'أولوية الحجز على الأماكن المشغولة', en: 'Queue priority on occupied spots')}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.6)),
                  ]),
                ).animate(delay: 1100.ms).fadeIn(duration: 400.ms).slideY(begin: 0.08, curve: Curves.easeOut),

                const SizedBox(height: 24),

                // ── CTA Buttons ────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.darkAccent, AppColors.darkAccent2],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: MaterialButton(
                    onPressed: () => context.go('/register'),
                    height: 56,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: isDark ? AppColors.darkBg : AppColors.lightBg,
                    child: Text(
                      t(language: lang, ar: 'ابدأ مجاناً 🚀', en: 'Get Started 🚀'),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: isDark ? AppColors.darkAccent : AppColors.lightAccent,
                      ),
                    ),
                  ),
                ).animate(delay: 1000.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                const SizedBox(height: 10),

                OutlinedButton(
                  onPressed: () => context.go('/login'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: Text(
                    t(language: lang, ar: 'تسجيل الدخول', en: 'Sign In'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                    ),
                  ),
                ).animate(delay: 1100.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                const SizedBox(height: 20),

                // ── Footer links ──────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _FooterLink(
                      label: t(language: lang, ar: 'الخصوصية', en: 'Privacy'),
                      onTap: () => context.go('/privacy'),
                    ),
                    Container(width: 1, height: 14,
                      color: (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.3)),
                    _FooterLink(
                      label: t(language: lang, ar: 'الشروط', en: 'Terms'),
                      onTap: () => context.go('/terms'),
                    ),
                    Container(width: 1, height: 14,
                      color: (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.3)),
                    _FooterLink(
                      label: t(language: lang, ar: 'اتصل بنا', en: 'Contact'),
                      onTap: () => context.go('/contact'),
                    ),
                  ],
                ).animate(delay: 1200.ms).fadeIn(duration: 400.ms),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(icon, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FooterLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: isDark ? AppColors.darkText3 : AppColors.lightText3,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
