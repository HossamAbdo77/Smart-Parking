import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../services/app_data_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';

class OverviewTab extends ConsumerWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final users = ref.watch(adminUsersProvider).valueOrNull ?? [];
    final reservations =
        ref.watch(adminReservationsProvider).valueOrNull ?? [];
    final locations = ref.watch(locationsProvider).valueOrNull ?? [];
    final logs = ref.watch(walletLogsProvider).valueOrNull ?? [];

    final int active = users.where((u) => u.status == 'active').length;
    final int suspended = users.where((u) => u.status == 'suspended').length;
    final int activeRes =
        reservations.where((r) => r.status == 'active').length;
    final int suspicious = logs.where((l) => l.suspicious).length;
    final int totalRevenue =
        reservations.fold(0, (s, r) => s + r.cost);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminUsersProvider);
        ref.invalidate(adminReservationsProvider);
        ref.invalidate(locationsProvider);
        ref.invalidate(walletLogsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (suspicious > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.red.withValues(alpha: 0.35)),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.red),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                      t(language: lang,
                          ar: 'تنبيه: حسابات موقوفة تلقائياً',
                          en: 'Alert: Auto-suspended accounts'),
                      style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.red),
                    ),
                    Text(
                      t(language: lang,
                          ar: 'اضغط لمراجعة السجلات المشبوهة.',
                          en: 'Tap to review suspicious logs.'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ]),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(adminControllerProvider.notifier)
                      .setTab(AdminTab.suspicious.index),
                  child: Text(
                      t(language: lang,
                          ar: 'مراجعة ←', en: 'Review →'),
                      style: TextStyle(
                          color: AppColors.red,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
            ),

          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
            children: [
              StatCard(
                emoji: '👥',
                label: t(language: lang, ar: 'المستخدمون', en: 'Total Users'),
                value: '${users.length}',
                color: AppColors.darkAccent,
              ),
              StatCard(
                emoji: '🎓',
                label: t(language: lang, ar: 'الطلاب', en: 'Students'),
                value: '${users.where((u) => u.category == 'student').length}',
                color: AppColors.green,
              ),
              StatCard(
                emoji: '👨‍🏫',
                label: t(language: lang, ar: 'الدكاترة', en: 'Faculty'),
                value: '${users.where((u) => u.category == 'faculty').length}',
                color: AppColors.yellow,
              ),
              StatCard(
                emoji: '✅',
                label: t(language: lang, ar: 'نشطون', en: 'Active'),
                value: '$active',
                color: AppColors.green,
              ),
              StatCard(
                emoji: '🚫',
                label: t(language: lang, ar: 'موقوفون', en: 'Suspended'),
                value: '$suspended',
                color: AppColors.red,
              ),
              StatCard(
                emoji: '🅿️',
                label: t(language: lang, ar: 'حجوزات نشطة', en: 'Active Bookings'),
                value: '$activeRes',
                color: AppColors.green,
              ),
              StatCard(
                emoji: '📍',
                label: t(language: lang, ar: 'المواقع', en: 'Locations'),
                value: '${locations.length}',
                color: AppColors.darkAccent2,
              ),
              StatCard(
                emoji: '💰',
                label: t(language: lang, ar: 'الإيرادات', en: 'Revenue'),
                value: '$totalRevenue EGP',
                color: AppColors.yellow,
              ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            t(language: lang, ar: '⚡ إجراءات سريعة', en: '⚡ Quick Actions'),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: QuickAction(
                emoji: '👥',
                label: t(language: lang, ar: 'المستخدمون', en: 'Users'),
                onTap: () => ref
                    .read(adminControllerProvider.notifier)
                    .setTab(AdminTab.users.index),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: QuickAction(
                emoji: '👜',
                label: t(language: lang, ar: 'شحن رصيد', en: 'Wallets'),
                onTap: () => ref
                    .read(adminControllerProvider.notifier)
                    .setTab(AdminTab.wallets.index),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: QuickAction(
                emoji: '📋',
                label: t(language: lang, ar: 'الحجوزات', en: 'Bookings'),
                onTap: () => ref
                    .read(adminControllerProvider.notifier)
                    .setTab(AdminTab.reservations.index),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
