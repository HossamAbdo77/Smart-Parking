import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart'; // languageProvider, themeModeProvider, t()
import '../../../core/widgets/glass_card.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(language: lang, ar: '⚙️ الإعدادات', en: '⚙️ Settings'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // ── Appearance ────────────────────────────────────────────────
          _SectionHeader(
            title: t(language: lang, ar: 'المظهر', en: 'Appearance'),
            icon: '🎨',
          ).animate().fadeIn(duration: 350.ms),

          const SizedBox(height: 10),

          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.dark_mode_rounded,
                  iconColor: AppColors.darkAccent,
                  title: t(language: lang, ar: 'الوضع الليلي', en: 'Dark Mode'),
                  trailing: Switch(
                    value: themeMode == ThemeMode.dark,
                    activeThumbColor: AppColors.darkAccent,
                    onChanged: (v) {
                      ref.read(themeModeProvider.notifier).state =
                          v ? ThemeMode.dark : ThemeMode.light;
                    },
                  ),
                ),
                _Divider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.language_rounded,
                  iconColor: AppColors.darkAccent2,
                  title: t(language: lang, ar: 'اللغة', en: 'Language'),
                  trailing: GestureDetector(
                    onTap: () {
                      final current = ref.read(languageProvider);
                      ref.read(languageProvider.notifier).state =
                          current == AppLanguage.ar
                              ? AppLanguage.en
                              : AppLanguage.ar;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.darkAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color:
                                AppColors.darkAccent.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        lang == AppLanguage.ar ? '🇸🇦 العربية' : '🇺🇸 English',
                        style: TextStyle(
                          color: AppColors.darkAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ).animate(delay: 50.ms).fadeIn(duration: 350.ms).slideY(
                begin: 0.06,
                duration: 350.ms,
                curve: Curves.easeOut,
              ),

          const SizedBox(height: 20),

          // ── Notifications ─────────────────────────────────────────────
          _SectionHeader(
            title: t(language: lang, ar: 'الإشعارات', en: 'Notifications'),
            icon: '🔔',
          ).animate(delay: 100.ms).fadeIn(duration: 350.ms),
          const SizedBox(height: 10),

          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.notifications_rounded,
                  iconColor: AppColors.orange,
                  title: t(
                      language: lang,
                      ar: 'إشعارات التطبيق',
                      en: 'Push Notifications'),
                  trailing: Switch(
                    value: _notificationsEnabled,
                    activeThumbColor: AppColors.darkAccent,
                    onChanged: (v) =>
                        setState(() => _notificationsEnabled = v),
                  ),
                ),
                _Divider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.email_rounded,
                  iconColor: AppColors.darkAccent,
                  title: t(
                      language: lang,
                      ar: 'إشعارات البريد',
                      en: 'Email Notifications'),
                  trailing: Switch(
                    value: _emailNotifications,
                    activeThumbColor: AppColors.darkAccent,
                    onChanged: (v) =>
                        setState(() => _emailNotifications = v),
                  ),
                ),
              ],
            ),
          ).animate(delay: 150.ms).fadeIn(duration: 350.ms).slideY(
                begin: 0.06,
                duration: 350.ms,
                curve: Curves.easeOut,
              ),

          const SizedBox(height: 20),

          // ── Support & Legal ───────────────────────────────────────────
          _SectionHeader(
            title:
                t(language: lang, ar: 'الدعم والقانوني', en: 'Support & Legal'),
            icon: '⚖️',
          ).animate(delay: 200.ms).fadeIn(duration: 350.ms),
          const SizedBox(height: 10),

          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.support_agent_rounded,
                  iconColor: AppColors.green,
                  title:
                      t(language: lang, ar: 'تواصل معنا', en: 'Contact Support'),
                  onTap: () => context.push('/contact'),
                ),
                _Divider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.privacy_tip_rounded,
                  iconColor: AppColors.darkAccent2,
                  title: t(
                      language: lang,
                      ar: 'سياسة الخصوصية',
                      en: 'Privacy Policy'),
                  onTap: () => context.push('/privacy'),
                ),
                _Divider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.gavel_rounded,
                  iconColor: AppColors.red,
                  title: t(
                      language: lang,
                      ar: 'الشروط والأحكام',
                      en: 'Terms & Conditions'),
                  onTap: () => context.push('/terms'),
                ),
              ],
            ),
          ).animate(delay: 250.ms).fadeIn(duration: 350.ms).slideY(
                begin: 0.06,
                duration: 350.ms,
                curve: Curves.easeOut,
              ),

          const SizedBox(height: 20),

          // ── App Info ──────────────────────────────────────────────────
          _SectionHeader(
            title: t(language: lang, ar: 'حول التطبيق', en: 'About'),
            icon: 'ℹ️',
          ).animate(delay: 300.ms).fadeIn(duration: 350.ms),
          const SizedBox(height: 10),

          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.info_rounded,
                  iconColor: AppColors.darkAccent,
                  title: t(
                      language: lang,
                      ar: 'إصدار التطبيق',
                      en: 'App Version'),
                  trailing: Text(
                    '1.0.0',
                    style: TextStyle(
                      color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                      fontSize: 12,
                    ),
                  ),
                ),
                _Divider(isDark: isDark),
                _SettingsTile(
                  icon: Icons.code_rounded,
                  iconColor: AppColors.darkText2,
                  title: t(
                      language: lang,
                      ar: 'مطور بـ Flutter',
                      en: 'Built with Flutter'),
                  trailing: Text(
                    '💙',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
          ).animate(delay: 350.ms).fadeIn(duration: 350.ms).slideY(
                begin: 0.06,
                duration: 350.ms,
                curve: Curves.easeOut,
              ),
        ],
      ),
    );
  }
}

// ── Helper widgets ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 6),
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: isDark ? AppColors.darkText2 : AppColors.lightText2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) trailing!
            else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 66,
      color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
    );
  }
}
