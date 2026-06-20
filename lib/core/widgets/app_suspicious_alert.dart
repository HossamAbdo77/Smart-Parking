import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import '../utils/app_text.dart';

class AppSuspiciousAlert extends ConsumerWidget {
  const AppSuspiciousAlert({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (count == 0) return const SizedBox.shrink();

    final lang = ref.watch(languageProvider);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(language: lang, ar: 'تنبيه: حسابات مشبوهة', en: 'Alert: Suspicious Accounts'),
                  style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w800, fontSize: 13),
                ),
                Text(
                  t(
                    language: lang,
                    ar: 'تم إيقاف $count حساب تلقائياً',
                    en: '$count accounts auto-suspended',
                  ),
                  style: const TextStyle(color: AppColors.darkText2, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
