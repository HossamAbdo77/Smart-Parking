import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../services/firebase_providers.dart';
import '../controllers/auth_controller.dart';

class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  bool _loading = false;

  Future<void> _checkVerified() async {
    final lang = ref.read(languageProvider);
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .checkAndFinalizeVerification();
      final profile = await ref.read(authServiceProvider).loadCurrentUserProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: '?? ??????? ?????.',
              en: 'Email verified successfully.',
            ),
          ),
        ),
      );
      context.go(profile?.isAdmin == true ? '/admin' : '/dashboard');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    final lang = ref.read(languageProvider);
    try {
      await ref.read(authServiceProvider).sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: '?? ????? ???? ????.',
              en: 'A new verification email was sent.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final email = ref.watch(firebaseAuthProvider).currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(t(language: lang, ar: '????? ???????', en: 'Verify Email')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t(
                        language: lang,
                        ar: '?? ????? ???? ??????? ???:',
                        en: 'Verification link sent to:',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t(
                        language: lang,
                        ar: '???? ??????? ????? ?????? ?? ???? ????? ????.',
                        en:
                            'Open your inbox, click the link, then tap verify here.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: t(
                language: lang,
                ar: 'تم التحقق',
                en: 'I Verified - Continue',
              ),
              isLoading: _loading,
              icon: const Icon(Icons.verified),
              onPressed: _checkVerified,
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _resend,
              child: Text(
                t(language: lang, ar: '????? ????? ??????', en: 'Resend Link'),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: Text(
                t(language: lang, ar: '?????? ??????', en: 'Back to Login'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
