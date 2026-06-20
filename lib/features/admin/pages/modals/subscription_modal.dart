import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../models/app_user.dart';
import '../../../../models/subscription_model.dart';
import '../../../../services/firebase_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';

const List<int> kDurationOptions = [7, 14, 30, 60, 90, 180, 365];

Future<bool> showSubscriptionModal(
  BuildContext context,
  WidgetRef ref,
  AppUser user,
  AppLanguage lang,
) async {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;
  final SubscriptionModel? sub =
      await ref.read(adminServiceProvider).fetchUserSubscription(user.uid);
  if (!context.mounted) return false;

  bool changed = false;

  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      int selectedDays = 30;

      return StatefulBuilder(
        builder: (ctx2, ss) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              t(language: lang, ar: '⭐ إدارة الباقة — ${user.fname ?? user.displayName}',
                  en: '⭐ Manage Plan — ${user.displayName}'),
              style: theme.textTheme.titleMedium,
            ),
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (sub != null && sub.isActive || user.plan == 'pro') ...[
                    if (sub != null && sub.isActive) ...[
                      Row(children: [
                        const Icon(Icons.check_circle, color: AppColors.green, size: 20),
                        const SizedBox(width: 8),
                        Text(t(language: lang, ar: '👑 Pro نشط', en: '👑 Pro Active'),
                            style: theme.textTheme.titleSmall?.copyWith(color: AppColors.green)),
                      ]),
                      const SizedBox(height: 8),
                      Text('${t(language: lang, ar: 'يبدأ:', en: 'Start:')} ${fmtDate(sub.startDate)}',
                          style: theme.textTheme.bodySmall),
                      Text('${t(language: lang, ar: 'ينتهي:', en: 'End:')} ${fmtDate(sub.endDate)}',
                          style: theme.textTheme.bodySmall),
                      Text('${t(language: lang, ar: 'الساعات المستخدمة:', en: 'Hours used:')} ${sub.hoursUsed ?? 0} / 30',
                          style: theme.textTheme.bodySmall),
                    ] else ...[
                      Row(children: [
                        const Icon(Icons.warning_amber_rounded, color: AppColors.orange, size: 20),
                        const SizedBox(width: 8),
                        Text(t(language: lang, ar: 'الباقة غير نشطة ولكن المستخدم Pro', en: 'Plan inactive but user is Pro'),
                            style: theme.textTheme.titleSmall?.copyWith(color: AppColors.orange)),
                      ]),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: ctx2,
                          builder: (c) => AlertDialog(
                            title: Text(t(language: lang, ar: 'تأكيد', en: 'Confirm')),
                            content: Text(t(language: lang, ar: 'إلغاء الباقة لهذا المستخدم؟',
                                en: 'Cancel this subscription?')),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false),
                                  child: Text(t(language: lang, ar: 'لا', en: 'No'))),
                              FilledButton(onPressed: () => Navigator.pop(c, true),
                                  child: Text(t(language: lang, ar: 'نعم', en: 'Yes'))),
                            ],
                          ),
                        );
                        if (ok != true || !ctx2.mounted) return;
                        try {
                          await ref.read(adminControllerProvider.notifier)
                              .cancelSubscription(sub?.id, user.uid, user.displayName);
                          if (!ctx2.mounted) return;
                          changed = true;
                          Navigator.pop(ctx2);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(t(language: lang, ar: 'تم إلغاء الباقة.',
                                en: 'Subscription cancelled.')),
                          ));
                        } catch (e) {
                          if (!ctx2.mounted) return;
                          ScaffoldMessenger.of(ctx2).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      },
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(t(language: lang, ar: 'إلغاء الباقة', en: 'Cancel Plan')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red.withValues(alpha: 0.12),
                        foregroundColor: AppColors.red,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ] else ...[
                    Row(children: [
                      const Icon(Icons.info_outline, color: AppColors.yellow, size: 20),
                      const SizedBox(width: 8),
                      Text(t(language: lang, ar: 'لا توجد باقة نشطة', en: 'No active plan'),
                          style: theme.textTheme.titleSmall),
                    ]),
                    const SizedBox(height: 16),
                    Text(
                      t(language: lang, ar: 'اختر المدة:', en: 'Select duration:'),
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: kDurationOptions.map((days) {
                        final bool sel = selectedDays == days;
                        return GestureDetector(
                          onTap: () => ss(() => selectedDays = days),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: sel
                                  ? colorScheme.primary.withValues(alpha: 0.12)
                                  : colorScheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: sel
                                    ? colorScheme.primary
                                    : colorScheme.onSurface.withValues(alpha: 0.15),
                                width: sel ? 1.8 : 1,
                              ),
                            ),
                            child: Text(
                              days >= 30
                                  ? '${days ~/ 30} ${t(language: lang, ar: 'شهر', en: 'mo')}'
                                  : '$days ${t(language: lang, ar: 'يوم', en: 'days')}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
                                color: sel ? colorScheme.primary : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        try {
                          await ref.read(adminControllerProvider.notifier).addSubscription(
                            uid: user.uid, plan: 'pro',
                            durationDays: selectedDays, hoursUsed: 0,
                            targetName: user.displayName,
                          );
                          if (!ctx2.mounted) return;
                          changed = true;
                          Navigator.pop(ctx2);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(
                              '$selectedDays ${t(language: lang, ar: 'يوم تم تفعيل الباقة بنجاح.',
                                  en: 'days Pro plan activated.')}',
                            ),
                          ));
                        } catch (e) {
                          if (!ctx2.mounted) return;
                          ScaffoldMessenger.of(ctx2).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      },
                      icon: const Icon(Icons.star_outline, size: 18),
                      label: Text(
                        '${t(language: lang, ar: 'تفعيل Pro', en: 'Activate Pro')} ($selectedDays ${t(language: lang, ar: 'يوم', en: 'days')})',
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.yellow.withValues(alpha: 0.15),
                        foregroundColor: AppColors.yellow,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t(language: lang, ar: 'إغلاق', en: 'Close')),
              ),
            ],
          );
        },
      );
    },
  );
  return changed;
}
