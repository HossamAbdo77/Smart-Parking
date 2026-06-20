import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../services/firebase_providers.dart';

class ContactPage extends ConsumerStatefulWidget {
  const ContactPage({super.key});

  @override
  ConsumerState<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends ConsumerState<ContactPage> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String _category = 'general';

  final _categories = [
    ('general', '💬', 'General'),
    ('booking', '🅿️', 'Booking Issue'),
    ('payment', '💳', 'Payment'),
    ('account', '👤', 'Account'),
    ('bug', '🐛', 'Bug Report'),
  ];

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLanguage lang) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    try {
      final emailjs = ref.read(emailJSServiceProvider);
      await emailjs.send(
        name: _subjectCtrl.text.trim(),
        email: _subjectCtrl.text.trim(),
        phone: '',
        subject: _category,
        message: _messageCtrl.text.trim(),
      );
    } catch (_) {
      // Fallback: save to Firestore contact collection
      try {
        await ref.read(firestoreProvider).collection('contacts').add({
          'subject': _subjectCtrl.text.trim(),
          'category': _category,
          'message': _messageCtrl.text.trim(),
          'createdAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _sending = false;
        _sent = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(language: lang, ar: '💬 تواصل معنا', en: '💬 Contact Support'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: _sent ? _buildSuccessState(lang, theme, isDark) : _buildForm(lang, theme, isDark, accentColor),
    );
  }

  Widget _buildSuccessState(AppLanguage lang, ThemeData theme, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.green.withValues(alpha: 0.12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.2),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Center(
                child: Text('✅', style: TextStyle(fontSize: 44)),
              ),
            )
                .animate()
                .scale(
                  duration: 600.ms,
                  curve: Curves.elasticOut,
                  begin: const Offset(0.4, 0.4),
                )
                .fadeIn(duration: 300.ms),
            const SizedBox(height: 28),
            Text(
              t(
                language: lang,
                ar: 'تم إرسال رسالتك!',
                en: 'Message Sent!',
              ),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ).animate(delay: 200.ms).fadeIn(duration: 400.ms),
            const SizedBox(height: 12),
            Text(
              t(
                language: lang,
                ar: 'شكرًا على تواصلك معنا. سنرد عليك في أقرب وقت ممكن.',
                en: 'Thank you for reaching out. We\'ll get back to you shortly.',
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                height: 1.5,
              ),
            ).animate(delay: 300.ms).fadeIn(duration: 400.ms),
            const SizedBox(height: 32),
            CustomButton(
              text: t(language: lang, ar: 'رسالة جديدة', en: 'Send Another'),
              onPressed: () => setState(() => _sent = false),
            ).animate(delay: 400.ms).fadeIn(duration: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(AppLanguage lang, ThemeData theme, bool isDark, Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            GlassCard(
              padding: const EdgeInsets.all(20),
              borderRadius: BorderRadius.circular(16),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accentColor, isDark ? AppColors.darkAccentD : AppColors.lightAccentD],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('🎧', style: TextStyle(fontSize: 28)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(
                            language: lang,
                            ar: 'فريق الدعم',
                            en: 'Support Team',
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t(
                            language: lang,
                            ar: 'نرد خلال 24 ساعة عادةً.',
                            en: 'We usually respond within 24 hours.',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkText2
                                : AppColors.lightText2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(duration: 400.ms)
                .slideY(begin: -0.1, duration: 400.ms, curve: Curves.easeOut),

            const SizedBox(height: 24),

            // Category selector
            Text(
              t(language: lang, ar: 'نوع المشكلة', en: 'Issue Category'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkText2 : AppColors.lightText2,
              ),
            ).animate(delay: 50.ms).fadeIn(duration: 350.ms),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories
                  .asMap()
                  .entries
                  .map((entry) {
                    final i = entry.key;
                    final cat = entry.value;
                    final selected = _category == cat.$1;
                    return GestureDetector(
                      onTap: () => setState(() => _category = cat.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accentColor.withValues(alpha: 0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? accentColor.withValues(alpha: 0.5)
                                : (isDark
                                        ? AppColors.darkText3
                                        : AppColors.lightText3)
                                    .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(cat.$2,
                                style: const TextStyle(fontSize: 13)),
                            const SizedBox(width: 6),
                            Text(
                              cat.$3,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? accentColor
                                    : (isDark
                                        ? AppColors.darkText2
                                        : AppColors.lightText2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate(delay: (i * 50).ms)
                        .fadeIn(duration: 300.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          duration: 300.ms,
                          curve: Curves.easeOut,
                        );
                  })
                  .toList(),
            ),

            const SizedBox(height: 24),

            CustomTextField(
              label: t(language: lang, ar: 'الموضوع', en: 'Subject'),
              controller: _subjectCtrl,
              isRequired: true,
            )
                .animate(delay: 100.ms)
                .fadeIn(duration: 350.ms)
                .slideY(begin: 0.1, duration: 350.ms, curve: Curves.easeOut),

            const SizedBox(height: 14),

            // Message field — multiline
            TextFormField(
              controller: _messageCtrl,
              minLines: 5,
              maxLines: 8,
              maxLength: 500,
              validator: (v) => (v?.trim().isEmpty ?? true)
                  ? t(language: lang, ar: 'الرسالة مطلوبة', en: 'Message is required')
                  : null,
              decoration: InputDecoration(
                labelText: t(language: lang, ar: 'الرسالة', en: 'Message'),
                alignLabelWithHint: true,
                counterStyle: TextStyle(
                  color: isDark ? AppColors.darkText3 : AppColors.lightText3,
                  fontSize: 11,
                ),
              ),
            )
                .animate(delay: 150.ms)
                .fadeIn(duration: 350.ms)
                .slideY(begin: 0.1, duration: 350.ms, curve: Curves.easeOut),

            const SizedBox(height: 28),

            CustomButton(
              text: t(language: lang, ar: 'إرسال الرسالة', en: 'Send Message'),
              isLoading: _sending,
              onPressed: () => _submit(lang),
              icon: const Icon(Icons.send_rounded, size: 18),
            )
                .animate(delay: 200.ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.2, duration: 400.ms, curve: Curves.easeOut),

            const SizedBox(height: 32),

            // Alternative contact methods
            Text(
              t(
                language: lang,
                ar: 'طرق تواصل أخرى',
                en: 'Other Ways to Reach Us',
              ),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkText2 : AppColors.lightText2,
              ),
            ).animate(delay: 250.ms).fadeIn(duration: 350.ms),
            const SizedBox(height: 12),
            ...[
              (Icons.email_rounded, accentColor, 'support@knowyourspot.app'),
              (Icons.phone_rounded, AppColors.green, '+20 100 000 0000'),
              (Icons.schedule_rounded, isDark ? AppColors.darkAccent2 : AppColors.lightAccentD,
                  t(language: lang, ar: '9 ص – 9 م (إجازة الجمعة)', en: 'Sun–Thu, 9 AM – 9 PM')),
            ]
                .asMap()
                .entries
                .map(
                  (e) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          Icon(e.value.$1, color: e.value.$2, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            e.value.$3,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.darkText
                                  : AppColors.lightText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate(delay: (280 + e.key * 60).ms)
                      .fadeIn(duration: 350.ms)
                      .slideX(begin: 0.06, duration: 350.ms, curve: Curves.easeOut),
                ),
          ],
        ),
      ),
    );
  }
}
