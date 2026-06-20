import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../models/app_user.dart';
import '../controllers/auth_controller.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final TextEditingController _nidController = TextEditingController();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  int _step = 1;
  bool _loading = false;
  AppUser? _account;
  bool _hasRealEmail = false;

  @override
  void dispose() {
    _nidController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _maskEmail(String email) {
    final int at = email.indexOf('@');
    if (at <= 1) return '***@***';
    final String user = email.substring(0, at);
    final String domain = email.substring(at + 1);
    final String visible =
        user.length <= 3 ? user.substring(0, 1) : user.substring(0, 3);
    final String stars = '*' * (user.length - visible.length).clamp(3, 12);
    return '$visible$stars@$domain';
  }

  Future<void> _findAccount() async {
    final lang = ref.read(languageProvider);
    final String nid = _nidController.text.trim();

    if (nid.length != 14) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'الرقم القومي يجب أن يكون 14 رقم.',
              en: 'National ID must be 14 digits.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final AppUser? account = await ref
          .read(authControllerProvider.notifier)
          .findAccountByNid(nid);
      if (account == null) {
        throw FirebaseAuthException(
          code: 'nid-not-found',
          message: 'No account found for this National ID.',
        );
      }

      final String email =
          (account.authEmail ?? account.email ?? '').trim().toLowerCase();
      final bool hasReal = email.isNotEmpty && !email.endsWith('@kys.app');

      setState(() {
        _account = account;
        _hasRealEmail = hasReal;
        _step = 2;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendResetEmail() async {
    final lang = ref.read(languageProvider);
    final AppUser? account = _account;
    if (account == null) return;

    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendResetEmailForUser(account);
      if (!mounted) return;
      setState(() => _step = 3);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'تم إرسال رابط إعادة التعيين.',
              en: 'Reset link sent successfully.',
            ),
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changePasswordDirectly() async {
    final lang = ref.read(languageProvider);
    final AppUser? account = _account;
    if (account == null) return;

    final String oldPass = _oldPasswordController.text;
    final String newPass = _newPasswordController.text;
    final String confirm = _confirmPasswordController.text;

    if (oldPass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'أدخل كلمة المرور الحالية.',
              en: 'Enter current password.',
            ),
          ),
        ),
      );
      return;
    }
    if (newPass.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل.',
              en: 'New password must be at least 8 characters.',
            ),
          ),
        ),
      );
      return;
    }
    if (newPass != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'كلمتا المرور غير متطابقتين.',
              en: 'Passwords do not match.',
            ),
          ),
        ),
      );
      return;
    }

    final String email = (account.authEmail ?? account.email ?? '').trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'لا يوجد بريد إلكتروني مرتبط بالحساب.',
              en: 'No email is attached to this account.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePasswordForSyntheticEmail(
            email: email,
            oldPassword: oldPass,
            newPassword: newPass,
          );
      if (!mounted) return;
      setState(() => _step = 3);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              language: lang,
              ar: 'تم تغيير كلمة المرور بنجاح.',
              en: 'Password changed successfully.',
            ),
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message ?? e.code)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    final String accountEmail =
        (_account?.authEmail ?? _account?.email ?? '').trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(language: lang, ar: 'استعادة كلمة المرور', en: 'Recover Password'),
          style: TextStyle(fontWeight: FontWeight.w800, color: textColor),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppColors.darkBg, AppColors.darkBg2, AppColors.darkBg3]
                : [AppColors.lightBg, AppColors.lightBg2, AppColors.lightBg3],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Step Progress ──────────────────────────────────────────
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(3, (int index) {
                    final int current = index + 1;
                    final bool active = _step == current;
                    final bool done = _step > current;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 28 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: done || active
                            ? LinearGradient(
                                colors: [accentColor, isDark ? AppColors.darkAccent2 : AppColors.lightAccentD],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              )
                            : null,
                        color: done || active
                            ? null
                            : (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  ['', 
                    t(language: lang, ar: 'التحقق من الهوية', en: 'Verify Identity'),
                    t(language: lang, ar: 'إعادة التعيين', en: 'Reset Password'),
                    t(language: lang, ar: 'تم بنجاح', en: 'Done'),
                  ][_step == 3 ? 3 : _step],
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, curve: Curves.easeOut),

            const SizedBox(height: 28),

            if (_step == 1) ..._buildStep1(lang, theme, isDark, accentColor, mutedColor, textColor),
            if (_step == 2 && _hasRealEmail) ..._buildStep2Email(lang, theme, isDark, accentColor, mutedColor, textColor, accountEmail),
            if (_step == 2 && !_hasRealEmail) ..._buildStep2Direct(lang, theme, isDark, accentColor, mutedColor, textColor),
            if (_step == 3) ..._buildStep3(lang, theme, isDark, accentColor, mutedColor),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStep1(AppLanguage lang, ThemeData theme, bool isDark, Color accentColor, Color mutedColor, Color textColor) {
    return [
      GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(18),
        borderColor: accentColor.withValues(alpha: 0.1),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accentColor, isDark ? AppColors.darkAccentD : AppColors.lightAccentD],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.fingerprint, color: Colors.black, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              t(language: lang, ar: 'أدخل الرقم القومي', en: 'Enter National ID'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: textColor),
            ),
            const SizedBox(height: 8),
            Text(
              t(language: lang, ar: 'للبحث عن حسابك المرتبط', en: 'to find your linked account'),
              style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _nidController,
              label: t(language: lang, ar: 'الرقم القومي', en: 'National ID'),
              keyboardType: TextInputType.number,
              prefixIcon: Icon(Icons.badge_outlined, color: accentColor, size: 20),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, curve: Curves.easeOut),

      const SizedBox(height: 16),

      CustomButton(
        text: t(language: lang, ar: 'البحث عن الحساب', en: 'Find Account'),
        isLoading: _loading,
        icon: const Icon(Icons.search, size: 18),
        onPressed: _findAccount,
      ).animate(delay: 150.ms).fadeIn(duration: 500.ms),
    ];
  }

  List<Widget> _buildStep2Email(AppLanguage lang, ThemeData theme, bool isDark, Color accentColor, Color mutedColor, Color textColor, String accountEmail) {
    return [
      GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(18),
        borderColor: accentColor.withValues(alpha: 0.1),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.email_outlined, color: AppColors.green, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              t(language: lang, ar: 'تم العثور على حسابك', en: 'Account Found'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: textColor),
            ),
            const SizedBox(height: 8),
            Text(
              t(language: lang, ar: 'سيتم إرسال رابط إعادة التعيين إلى:', en: 'Reset link will be sent to:'),
              style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accentColor.withValues(alpha: 0.15)),
              ),
              child: Text(
                _maskEmail(accountEmail),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, curve: Curves.easeOut),

      const SizedBox(height: 16),

      CustomButton(
        text: t(language: lang, ar: 'إرسال رابط إعادة التعيين', en: 'Send Reset Link'),
        isLoading: _loading,
        icon: const Icon(Icons.send_rounded, size: 18),
        onPressed: _sendResetEmail,
      ).animate(delay: 100.ms).fadeIn(duration: 500.ms),

      const SizedBox(height: 8),

      Center(
        child: TextButton(
          onPressed: _loading ? null : () => setState(() => _step = 1),
          child: Text(
            t(language: lang, ar: 'تغيير الرقم القومي', en: 'Change National ID'),
            style: TextStyle(color: mutedColor, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
      ).animate(delay: 150.ms).fadeIn(duration: 400.ms),
    ];
  }

  List<Widget> _buildStep2Direct(AppLanguage lang, ThemeData theme, bool isDark, Color accentColor, Color mutedColor, Color textColor) {
    return [
      GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: BorderRadius.circular(18),
        borderColor: accentColor.withValues(alpha: 0.1),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.key, color: AppColors.orange, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              t(language: lang, ar: 'تغيير كلمة المرور', en: 'Change Password'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              t(language: lang, ar: 'الحساب لا يستخدم بريد حقيقي. أدخل كلمة المرور الحالية والجديدة.', en: 'This account doesn\'t use a real email. Enter current & new password.'),
              style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            CustomTextField(
              controller: _oldPasswordController,
              label: t(language: lang, ar: 'كلمة المرور الحالية', en: 'Current Password'),
              obscureText: true,
              prefixIcon: Icon(Icons.lock_clock_outlined, color: accentColor, size: 20),
            ),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _newPasswordController,
              label: t(language: lang, ar: 'كلمة المرور الجديدة', en: 'New Password'),
              obscureText: true,
              prefixIcon: Icon(Icons.lock_outline, color: accentColor, size: 20),
            ),
            const SizedBox(height: 10),
            CustomTextField(
              controller: _confirmPasswordController,
              label: t(language: lang, ar: 'تأكيد كلمة المرور', en: 'Confirm Password'),
              obscureText: true,
              prefixIcon: Icon(Icons.lock_reset_outlined, color: accentColor, size: 20),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, curve: Curves.easeOut),

      const SizedBox(height: 16),

      CustomButton(
        text: t(language: lang, ar: 'تغيير كلمة المرور', en: 'Change Password'),
        isLoading: _loading,
        icon: const Icon(Icons.key, size: 18),
        onPressed: _changePasswordDirectly,
      ).animate(delay: 100.ms).fadeIn(duration: 500.ms),
    ];
  }

  List<Widget> _buildStep3(AppLanguage lang, ThemeData theme, bool isDark, Color accentColor, Color mutedColor) {
    return [
      GlassCard(
        padding: const EdgeInsets.all(32),
        borderRadius: BorderRadius.circular(18),
        borderColor: AppColors.green.withValues(alpha: 0.2),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.green.withValues(alpha: 0.1),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.2),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 48),
            ).animate().scale(
              duration: 600.ms,
              curve: Curves.elasticOut,
              begin: const Offset(0.4, 0.4),
            ),
            const SizedBox(height: 20),
            Text(
              t(language: lang, ar: 'تم بنجاح ✅', en: 'Success ✅'),
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ).animate(delay: 200.ms).fadeIn(duration: 400.ms),
            const SizedBox(height: 8),
            Text(
              _hasRealEmail
                  ? t(language: lang, ar: 'تم إرسال رابط الاستعادة. افحص بريدك الإلكتروني.', en: 'Recovery link sent. Please check your inbox.')
                  : t(language: lang, ar: 'تم تغيير كلمة المرور بنجاح.', en: 'Your password has been updated successfully.'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: mutedColor, height: 1.5),
            ).animate(delay: 300.ms).fadeIn(duration: 400.ms),
          ],
        ),
      ).animate().fadeIn(duration: 500.ms),

      const SizedBox(height: 20),

      CustomButton(
        text: t(language: lang, ar: 'العودة لتسجيل الدخول', en: 'Back to Sign In'),
        icon: const Icon(Icons.login, size: 18),
        onPressed: () => context.go('/login'),
      ).animate(delay: 400.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),
    ];
  }
}
