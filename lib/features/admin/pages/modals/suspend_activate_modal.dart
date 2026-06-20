import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../models/app_user.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';

Future<bool?> showSuspendActivateModal(
  BuildContext context,
  WidgetRef ref,
  AppUser user,
  AppLanguage lang,
) async {
  final bool isSuspending = user.status != 'suspended';
  final Color actionColor = isSuspending ? AppColors.red : AppColors.green;
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, ss) {
        bool loading = false;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(children: [
            Icon(
              isSuspending ? Icons.block : Icons.check_circle_outline,
              color: actionColor,
            ),
            const SizedBox(width: 8),
            Text(
              isSuspending
                  ? t(language: lang, ar: '🚫 إيقاف الحساب', en: '🚫 Suspend Account')
                  : t(language: lang, ar: '✅ تفعيل الحساب', en: '✅ Activate Account'),
              style: theme.textTheme.titleSmall?.copyWith(color: actionColor),
            ),
          ]),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                    backgroundImage: user.photoURL != null
                        ? NetworkImage(user.photoURL!)
                        : null,
                    child: user.photoURL == null
                        ? Text(
                            (user.fname?.isNotEmpty == true ? user.fname![0] : 'U')
                                .toUpperCase(),
                            style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 18),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.displayName, style: theme.textTheme.titleSmall),
                        Text(user.email ?? '', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  AppBadge(
                    label: user.status ?? '-',
                    color: statusColor(user.status ?? ''),
                  ),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(children: [
                    _infoRow(ctx,
                        t(language: lang, ar: 'النوع', en: 'Type'), user.category ?? '-'),
                    const SizedBox(height: 6),
                    _infoRow(ctx, 'NID', user.nid ?? '-'),
                    const SizedBox(height: 6),
                    _infoRow(ctx,
                        t(language: lang, ar: 'الرصيد', en: 'Balance'),
                        '${user.walletBalance ?? 0} EGP'),
                    const SizedBox(height: 6),
                    _infoRow(ctx,
                        t(language: lang, ar: 'السيارة', en: 'Vehicle'), user.vehicle ?? '-'),
                  ]),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: actionColor.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: actionColor.withValues(alpha: 0.2)),
                  ),
                  child: Row(children: [
                    Icon(
                      isSuspending ? Icons.warning_amber_rounded : Icons.info_outline,
                      color: actionColor, size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isSuspending
                            ? t(language: lang, ar: 'سيتم إيقاف المستخدم ومنعه من تسجيل الدخول.',
                                en: 'User will be suspended and blocked from logging in.')
                            : t(language: lang, ar: 'سيتم إعادة تفعيل حساب المستخدم بالكامل.',
                                en: 'User account will be fully reactivated.'),
                        style: TextStyle(
                            color: actionColor, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]),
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
              onPressed: loading ? null : () async {
                ss(() => loading = true);
                try {
                  final String next = isSuspending ? 'suspended' : 'active';
                  await ref.read(adminControllerProvider.notifier).updateUser(
                    uid: user.uid,
                    targetName: user.displayName,
                    logAction: isSuspending ? 'user_suspend' : 'user_activate',
                    payload: {
                      'status': next,
                      if (next == 'suspended') 'suspendReason': 'admin_action',
                      if (next == 'active') ...{
                        'suspendReason': null,
                        if (user.status == 'suspended' && user.category == 'suspended')
                          'category': 'student',
                      },
                    },
                  );
                  if (!ctx2.mounted) return;
                  Navigator.pop(ctx, true);
                } catch (e) {
                  ss(() => loading = false);
                  if (!ctx2.mounted) return;
                  ScaffoldMessenger.of(ctx2).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: actionColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: loading
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(
                      isSuspending
                          ? t(language: lang, ar: '🚫 إيقاف', en: '🚫 Suspend')
                          : t(language: lang, ar: '✅ تفعيل', en: '✅ Activate'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
}

Widget _infoRow(BuildContext ctx, String label, String value) {
  final theme = Theme.of(ctx);
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(value, style: theme.textTheme.titleSmall),
      Text(label, style: theme.textTheme.labelSmall),
    ],
  );
}
