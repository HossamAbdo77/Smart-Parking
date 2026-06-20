import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/firebase_providers.dart';
import '../theme/app_colors.dart';
import '../utils/app_text.dart';

class AppVerifyBanner extends ConsumerStatefulWidget {
  const AppVerifyBanner({super.key});

  @override
  ConsumerState<AppVerifyBanner> createState() => _AppVerifyBannerState();
}

class _AppVerifyBannerState extends ConsumerState<AppVerifyBanner> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final user = ref.watch(firebaseAuthProvider).currentUser;
    if (user == null || user.emailVerified) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.yellow.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: const BoxDecoration(
              color: AppColors.yellow,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t(language: lang, ar: 'رجاءً تأكيد بريدك الإلكتروني', en: 'Please verify your email'),
              style: const TextStyle(
                color: AppColors.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 28,
            child: TextButton(
              onPressed: _loading ? null : _resend,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: AppColors.yellow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: AppColors.yellow.withValues(alpha: 0.4)),
                ),
              ),
              child: _loading
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(
                      t(language: lang, ar: 'أرسل', en: 'Resend'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _resend() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(
          language: ref.read(languageProvider),
          ar: 'تم إرسال رابط التوثيق',
          en: 'Verification link sent',
        )),
      ));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }
}
