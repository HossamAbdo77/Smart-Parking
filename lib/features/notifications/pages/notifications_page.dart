import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/shimmer_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/reservation.dart';
import '../../../services/app_data_providers.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final reservationsAsync = ref.watch(myReservationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(language: lang, ar: '🔔 الإشعارات', en: '🔔 Notifications'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: accentColor,
          labelColor: accentColor,
          unselectedLabelColor:
              isDark ? AppColors.darkText2 : AppColors.lightText2,
          tabs: [
            Tab(text: t(language: lang, ar: 'الحجوزات', en: 'Bookings')),
            Tab(text: t(language: lang, ar: 'النظام', en: 'System')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── Bookings notifications (from reservations stream) ──────────
          reservationsAsync.when(
            loading: () => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ShimmerCard(height: 80, width: double.infinity),
                const SizedBox(height: 10),
                const ShimmerCard(height: 80, width: double.infinity),
                const SizedBox(height: 10),
                const ShimmerCard(height: 80, width: double.infinity),
              ],
            ),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (reservations) {
              if (reservations.isEmpty) {
                return EmptyState(
                  emoji: '🔔',
                  title: t(
                    language: lang,
                    ar: 'لا يوجد إشعارات',
                    en: 'No notifications yet',
                  ),
                  subtitle: t(
                    language: lang,
                    ar: 'ستظهر إشعاراتك هنا عند حجز مكان.',
                    en: 'Your booking notifications will appear here.',
                  ),
                );
              }

              return RefreshIndicator(
                color: accentColor,
                onRefresh: () async {
                  ref.invalidate(myReservationsProvider);
                },
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: reservations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final r = reservations[i];
                    return _BookingNotificationTile(
                      reservation: r,
                      lang: lang,
                    )
                        .animate(delay: (i * 60).ms)
                        .fadeIn(duration: 350.ms)
                        .slideX(
                          begin: 0.08,
                          duration: 350.ms,
                          curve: Curves.easeOut,
                        );
                  },
                ),
              );
            },
          ),

          // ── System notifications (static / future FCM) ─────────────────
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _SystemNotificationTile(
                icon: Icons.system_update_rounded,
                color: accentColor,
                title: t(
                  language: lang,
                  ar: 'مرحباً بك في كنو يور سبوت',
                  en: 'Welcome to Know Your Spot',
                ),
                body: t(
                  language: lang,
                  ar: 'التطبيق جاهز للاستخدام. احجز مكانك الآن!',
                  en: 'The app is ready. Book your first parking spot!',
                ),
                time: 'Now',
              )
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .slideX(
                    begin: 0.08,
                    duration: 350.ms,
                    curve: Curves.easeOut,
                  ),
              const SizedBox(height: 10),
              _SystemNotificationTile(
                icon: Icons.security_rounded,
                color: AppColors.green,
                title: t(
                  language: lang,
                  ar: 'تأمين حسابك',
                  en: 'Account Secured',
                ),
                body: t(
                  language: lang,
                  ar: 'بريدك الإلكتروني تم التحقق منه بنجاح.',
                  en: 'Your email has been verified successfully.',
                ),
                time: t(language: lang, ar: 'اليوم', en: 'Today'),
              )
                  .animate(delay: 60.ms)
                  .fadeIn(duration: 350.ms)
                  .slideX(
                    begin: 0.08,
                    duration: 350.ms,
                    curve: Curves.easeOut,
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Booking notification tile ───────────────────────────────────────────────

class _BookingNotificationTile extends StatelessWidget {
  final Reservation reservation;
  final AppLanguage lang;

  const _BookingNotificationTile({
    required this.reservation,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final icon = reservation.status == 'active'
        ? Icons.local_parking_rounded
        : reservation.status == 'done'
            ? Icons.check_circle_rounded
            : Icons.cancel_rounded;

    final color = reservation.status == 'active'
        ? AppColors.green
        : reservation.status == 'done'
            ? AppColors.darkText2
            : AppColors.red;

    final timeStr = DateFormat('MMM d, HH:mm').format(
      reservation.startTime.toLocal(),
    );

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t(
                          language: lang,
                          ar: 'حجز مكان — ${reservation.slotId}',
                          en: 'Slot Booking — ${reservation.slotId}',
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    StatusBadge(status: reservation.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${reservation.cost} EGP · $timeStr',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color:
                        isDark ? AppColors.darkText2 : AppColors.lightText2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── System notification tile ────────────────────────────────────────────────

class _SystemNotificationTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String time;

  const _SystemNotificationTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            isDark ? AppColors.darkText3 : AppColors.lightText3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color:
                        isDark ? AppColors.darkText2 : AppColors.lightText2,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
