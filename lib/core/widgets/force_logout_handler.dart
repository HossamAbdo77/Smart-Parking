import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/app_data_providers.dart';
import '../../services/firebase_providers.dart';
import '../theme/app_colors.dart';
import '../utils/app_text.dart';

/// Widget that listens for forceLogout changes on the user document.
/// Place this high in the widget tree (e.g., in the DashboardShell or app root).
/// When forceLogout is detected, it shows a toast with the reason and signs out.
class ForceLogoutHandler extends ConsumerWidget {
  const ForceLogoutHandler({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);

    ref.listen<AsyncValue<Map<String, dynamic>?>>(
      forceLogoutWatchProvider,
      (_, next) {
        next.whenData((Map<String, dynamic>? data) {
          if (data == null) return;
          final String reason = data['reason'] as String? ?? '';

          String message;
          switch (reason) {
            case 'password_changed':
              message = t(
                language: lang,
                ar: 'تم تغيير كلمة المرور بواسطة المشرف. سيتم تسجيل الخروج...',
                en: 'Password changed by admin. Signing out...',
              );
              break;
            case 'email_changed':
              message = t(
                language: lang,
                ar: 'تم تغيير البريد الإلكتروني بواسطة المشرف. سيتم تسجيل الخروج...',
                en: 'Email changed by admin. Signing out...',
              );
              break;
            case 'nid_changed':
              message = t(
                language: lang,
                ar: 'تم تغيير الرقم القومي بواسطة المشرف.',
                en: 'NID changed by admin.',
              );
              break;
            case 'account_deleted':
              message = t(
                language: lang,
                ar: 'تم حذف الحساب بواسطة المشرف.',
                en: 'Account deleted by admin.',
              );
              break;
            case 'multiple_changes':
              message = t(
                language: lang,
                ar: 'تم إجراء تغييرات متعددة على الحساب بواسطة المشرف. سيتم تسجيل الخروج...',
                en: 'Multiple changes made by admin. Signing out...',
              );
              break;
            default:
              message = t(
                language: lang,
                ar: 'تم تسجيل الخروج بواسطة المشرف.',
                en: 'Signed out by admin.',
              );
          }

          final int delayMs = reason == 'account_deleted' ? 2500 : 5000;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.yellow, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
              duration: Duration(milliseconds: delayMs + 500),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );

          Future<void>.delayed(Duration(milliseconds: delayMs), () async {
            ref.read(forceLogoutServiceProvider).clearForceLogout(data['uid'] as String);
            await ref.read(authServiceProvider).signOut();
            if (context.mounted) {
              context.go('/login');
            }
          });
        });
      },
    );

    return child;
  }
}
