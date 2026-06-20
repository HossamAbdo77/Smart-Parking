import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../services/firebase_providers.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';

final activityLogProvider =
    StreamProvider.autoDispose<List<ActivityLogEntry>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('activityLog')
      .orderBy('time', descending: true)
      .limit(200)
      .snapshots()
      .map((snap) => snap.docs
          .map(ActivityLogEntry.fromDoc)
          .toList());
});

class LogsTab extends ConsumerWidget {
  const LogsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final walletLogs = ref.watch(walletLogsProvider).valueOrNull ?? [];
    final activityLogs = ref.watch(activityLogProvider).valueOrNull ?? [];

    const List<_LogTab> tabs = [
      _LogTab(name: 'Wallet', nameAr: 'المحفظة', icon: Icons.account_balance_wallet_outlined),
      _LogTab(name: 'Activity', nameAr: 'النشاط', icon: Icons.history),
    ];

    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Material(
          color: Colors.transparent,
          child: TabBar(
            labelColor: colorScheme.primary,
            unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            indicatorColor: colorScheme.primary,
            tabs: tabs.map((t) => Tab(
              icon: Icon(t.icon, size: 18),
              child: Text(lang == AppLanguage.ar ? t.nameAr : t.name),
            )).toList(),
          ),
        ),
        Expanded(
          child: TabBarView(children: [
            RefreshIndicator(
              onRefresh: () async { ref.invalidate(walletLogsProvider); },
              child: walletLogs.isEmpty
                  ? ListView(children: [
                      EmptyState(
                        emoji: '📝',
                        message: t(language: lang,
                            ar: 'مفيش أحداث مسجّلة بعد.',
                            en: 'No events logged yet.'),
                      ),
                    ])
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: walletLogs.length,
                      itemBuilder: (_, int i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: WalletLogCard(log: walletLogs[i]),
                      ),
                    ),
            ),
            RefreshIndicator(
              onRefresh: () async { ref.invalidate(activityLogProvider); },
              child: activityLogs.isEmpty
                  ? ListView(children: [
                      EmptyState(
                        emoji: '📋',
                        message: t(language: lang,
                            ar: 'لا توجد أحداث نشاط بعد.',
                            en: 'No activity logged yet.'),
                      ),
                    ])
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: activityLogs.length,
                      itemBuilder: (_, int i) => ActivityLogCard(entry: activityLogs[i]),
                    ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _LogTab {
  const _LogTab({
    required this.name,
    required this.nameAr,
    required this.icon,
  });
  final String name;
  final String nameAr;
  final IconData icon;
}
