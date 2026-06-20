import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';
import '../controllers/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberEmail = true;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      final remembered = await ref
          .read(authControllerProvider.notifier)
          .getRememberedEmail();
      if (remembered != null && mounted) {
        _emailController.text = remembered;
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final lang = ref.read(languageProvider);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            rememberEmail: _rememberEmail,
          );

      final isVerified =
          ref.read(firebaseAuthProvider).currentUser?.emailVerified ?? false;

      if (!isVerified) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              t(
                language: lang,
                ar: 'البريد الإلكتروني غير موثق.',
                en: 'Email not verified.',
              ),
            ),
          ),
        );
        context.go('/verify-email');
        return;
      }

      if (result.requireNidVerification) {
        final success = await _showNidDialog(result.user.nid);
        if (!success) return;
      }

      if (!mounted) return;
      context.go('/dashboard');
    } on FirebaseAuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_authError(lang, e))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _loginWithGoogle() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authControllerProvider.notifier).signInWithGoogle();

      final firebaseUser = ref.read(firebaseAuthProvider).currentUser;
      if (firebaseUser == null) return;

      final profile = await ref.read(userServiceProvider).getUser(firebaseUser.uid);

      if (!mounted) return;

      if (profile != null) {
        context.go('/dashboard');
      } else {
        context.go('/google-register', extra: {
          'uid': firebaseUser.uid,
          'email': firebaseUser.email ?? '',
          'fname': firebaseUser.displayName?.split(' ').first ?? '',
          'lname': firebaseUser.displayName?.split(' ').skip(1).join(' ') ?? '',
        });
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<bool> _showNidDialog(String? expectedNid) async {
    final lang = ref.read(languageProvider);
    final controller = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBg2 : AppColors.lightCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          t(language: lang, ar: 'تأكيد الرقم القومي', en: 'Verify ID'),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: t(language: lang, ar: 'الرقم القومي', en: 'National ID'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context, true);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  String _authError(AppLanguage lang, FirebaseAuthException e) {
    return e.message ?? e.code;
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final loading = ref.watch(authControllerProvider).isLoading;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    return Scaffold(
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                borderRadius: BorderRadius.circular(24),
                blur: 20,
                opacity: 0.06,
                borderColor: accentColor.withValues(alpha: 0.12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Logo ──────────────────────────────────────────────
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/2.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    ).animate().scale(
                      duration: 800.ms,
                      curve: Curves.elasticOut,
                      begin: const Offset(0.6, 0.6),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      t(language: lang, ar: 'مرحباً بعودتك', en: 'Welcome Back'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: textColor,
                      ),
                    ).animate(delay: 150.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 6),

                    Text(
                      t(language: lang, ar: 'سجل دخولك لمواصلة الحجز', en: 'Sign in to continue booking'),
                      style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
                    ).animate(delay: 200.ms).fadeIn(duration: 500.ms),

                    const SizedBox(height: 28),

                    CustomTextField(
                      label: t(language: lang, ar: 'البريد الإلكتروني', en: 'Email'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      isRequired: true,
                      prefixIcon: Icon(Icons.email_outlined, color: accentColor, size: 20),
                    ).animate(delay: 250.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      validator: (v) => (v?.isEmpty ?? true)
                          ? t(language: lang, ar: 'كلمة المرور مطلوبة', en: 'Password is required')
                          : null,
                      decoration: InputDecoration(
                        labelText: t(language: lang, ar: 'كلمة المرور', en: 'Password'),
                        prefixIcon: Icon(Icons.lock_outlined, color: accentColor, size: 20),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                        ),
                        filled: true,
                        fillColor: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: accentColor.withValues(alpha: 0.22)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: accentColor.withValues(alpha: 0.14)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: accentColor, width: 2),
                        ),
                      ),
                    ).animate(delay: 300.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 6),

                    Row(
                      children: [
                        SizedBox(
                          height: 32,
                          child: Checkbox(
                            value: _rememberEmail,
                            onChanged: (v) => setState(() => _rememberEmail = v ?? true),
                            fillColor: WidgetStatePropertyAll(accentColor.withValues(alpha: 0.2)),
                            checkColor: accentColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        Text(
                          t(language: lang, ar: 'تذكر البريد الإلكتروني', en: 'Remember email'),
                          style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
                        ),
                      ],
                    ).animate(delay: 350.ms).fadeIn(duration: 400.ms),

                    const SizedBox(height: 20),

                    CustomButton(
                      text: t(language: lang, ar: 'تسجيل الدخول', en: 'Sign In'),
                      isLoading: loading,
                      onPressed: _login,
                    ).animate(delay: 400.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(child: Divider(color: mutedColor.withValues(alpha: 0.2))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            t(language: lang, ar: 'أو', en: 'OR'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: mutedColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: mutedColor.withValues(alpha: 0.2))),
                      ],
                    ).animate(delay: 450.ms).fadeIn(duration: 400.ms),

                    const SizedBox(height: 20),

                    OutlinedButton.icon(
                      onPressed: loading ? null : _loginWithGoogle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: mutedColor.withValues(alpha: 0.3)),
                        ),
                      ),
                      icon: const Icon(Icons.login_rounded, size: 20),
                      label: Text(
                        t(language: lang, ar: 'متابعة مع Google', en: 'Continue with Google'),
                        style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                      ),
                    ).animate(delay: 500.ms).fadeIn(duration: 500.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.apple),
                        label: Text(
                          t(language: lang, ar: 'Apple — قريباً', en: 'Apple — Coming Soon'),
                          style: TextStyle(fontWeight: FontWeight.w700, color: textColor),
                        ),
                      ).animate(delay: 550.ms).fadeIn(duration: 500.ms),
                    ],

                    const SizedBox(height: 8),

                    TextButton(
                      onPressed: () => context.go('/forgot-password'),
                      child: Text(
                        t(language: lang, ar: 'نسيت كلمة المرور؟', en: 'Forgot password?'),
                        style: TextStyle(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ).animate(delay: 600.ms).fadeIn(duration: 500.ms),

                    TextButton(
                      onPressed: () => context.go('/register'),
                      child: RichText(
                        text: TextSpan(
                          text: t(language: lang, ar: 'ليس لديك حساب؟ ', en: 'No account? '),
                          style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
                          children: [
                            TextSpan(
                              text: t(language: lang, ar: 'أنشئ واحد', en: 'Create one'),
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate(delay: 650.ms).fadeIn(duration: 500.ms),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 800.ms, curve: Curves.easeOutQuad).slideY(begin: 0.08, end: 0),
          ),
        ),
      ),
    );
  }
}
