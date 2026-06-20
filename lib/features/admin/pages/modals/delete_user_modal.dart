import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../models/app_user.dart';
import '../../controllers/admin_controller.dart';

Future<bool?> showDeleteUserModal(
  BuildContext context,
  WidgetRef ref,
  AppUser user,
  AppLanguage lang,
) async {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, ss) {
        bool confirming = false;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.red),
            const SizedBox(width: 8),
            Text(t(language: lang, ar: 'تأكيد الحذف', en: 'Confirm Delete'),
                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.red)),
          ]),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                  child: Text(
                    (user.fname?.isNotEmpty == true ? user.fname![0] : 'U')
                        .toUpperCase(),
                    style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 24),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  user.displayName.isEmpty ? '-' : user.displayName,
                  style: theme.textTheme.titleSmall,
                ),
                Text(user.email ?? '',
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.red.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.red.withValues(alpha: 0.2)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.error_outline, color: AppColors.red, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t(language: lang,
                            ar: 'لا يمكن التراجع عن هذه العملية. سيتم حذف جميع بيانات المستخدم بالكامل.',
                            en: 'This action cannot be undone. All user data will be permanently deleted.'),
                        style: TextStyle(
                          color: AppColors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _detailRow(ctx, 'NID', user.nid ?? '-'),
                      _detailRow(ctx,
                          t(language: lang, ar: 'النوع', en: 'Type'),
                          user.category ?? '-'),
                      _detailRow(ctx,
                          t(language: lang, ar: 'الحالة', en: 'Status'),
                          user.status ?? '-'),
                      _detailRow(ctx,
                          t(language: lang, ar: 'الرصيد', en: 'Balance'),
                          '${user.walletBalance ?? 0} EGP'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: confirming
                  ? null
                      : () async {
                      ss(() => confirming = true);
                      try {
                        await ref.read(adminControllerProvider.notifier)
                            .deleteUserFully(user.uid, user.displayName);
                        if (!ctx2.mounted) return;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (ctx2.mounted) Navigator.pop(ctx, true);
                        });
                      } catch (e) {
                        if (!ctx2.mounted) return;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (ctx2.mounted) Navigator.pop(ctx, false);
                        });
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: confirming
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(t(language: lang, ar: '🗑 حذف نهائي', en: '🗑 Delete'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
}

Widget _detailRow(BuildContext ctx, String label, String value) {
  final theme = Theme.of(ctx);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(value, style: theme.textTheme.titleSmall),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    ),
  );
}
