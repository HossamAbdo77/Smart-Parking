import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';

class SuspiciousTab extends ConsumerWidget {
  const SuspiciousTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final logs = ref.watch(walletLogsProvider).valueOrNull ?? [];
    final List<WalletLogEntry> flagged = logs.where((l) => l.suspicious).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.red.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.red.withValues(alpha: 0.25)),
          ),
          child: Text(
            t(language: lang,
                ar: 'حسابات موقوفة تلقائياً بسبب تجاوز حد الرصيد (100,000 جنيه)',
                en: 'Accounts auto-suspended for exceeding wallet threshold (100,000 EGP)'),
            style: theme.textTheme.titleSmall?.copyWith(color: AppColors.red),
          ),
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () async { ref.invalidate(walletLogsProvider); },
          child: flagged.isEmpty
              ? ListView(children: [
                  EmptyState(
                    emoji: '✅',
                    message: t(language: lang,
                        ar: 'لا توجد سجلات مشبوهة حالياً.',
                        en: 'No suspicious logs found.'),
                  ),
                ])
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: flagged.length,
                  itemBuilder: (_, int i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WalletLogCard(log: flagged[i]),
                  ),
                ),
        ),
      ),
    ]);
  }
}
