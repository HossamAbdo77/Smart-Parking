import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_user_avatar.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/app_settings_tiles.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../models/app_user.dart';
import '../../../models/location_model.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';
import '../../auth/controllers/auth_controller.dart';
import '../profile/models/workplace_model.dart';
import '../profile/providers/profile_provider.dart';
import '../pages/widgets/workplace_card.dart';
import '../pages/widgets/workplace_type_selector.dart';
import '../pages/widgets/secondary_workplace_list.dart';
import '../pages/widgets/add_secondary_workplace_modal.dart';
import '../pages/widgets/recharge_modal.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  final _fnameController = TextEditingController();
  final _lnameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _vehicleController = TextEditingController();
  String? _profileBoundUid;

  @override
  void dispose() {
    _fnameController.dispose();
    _lnameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  void _bindProfile(AppUser user) {
    if (_profileBoundUid == user.uid) return;
    _profileBoundUid = user.uid;
    _fnameController.text = user.fname ?? '';
    _lnameController.text = user.lname ?? '';
    _phoneController.text = user.phone ?? '';
    _vehicleController.text = user.vehicle ?? '';
  }

  Future<void> _saveProfile(AppUser user) async {
    try {
      await ref.read(profileProvider.notifier).saveProfile(
        user: user,
        fname: _fnameController.text.trim(),
        lname: _lnameController.text.trim(),
        phone: _phoneController.text.trim(),
        vehicle: _vehicleController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(language: ref.read(languageProvider), ar: 'تم حفظ البيانات ✅', en: 'Profile saved ✅')),
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _changeMainWorkplace(AppUser user) async {
    final lang = ref.read(languageProvider);
    String? selectedType = user.workplaceType;
    LocationModel? selectedLocation;

    final locations = ref.read(locationsProvider).valueOrNull ?? [];
    if (user.workplaceId != null) {
      selectedLocation = locations.where((l) => l.id == user.workplaceId).firstOrNull;
    }

    final result = await showModalBottomSheet<LocationModel>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _ChangeMainWorkplaceSheet(
        initialType: selectedType,
        initialLocation: selectedLocation,
      ),
    );

    if (result != null && mounted) {
      try {
        await ref.read(profileProvider.notifier).updateMainWorkplace(user: user, location: result);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تم تغيير مكان العمل.', en: 'Workplace updated.')),
        ));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _addSecondaryWorkplace(AppUser user) async {
    final lang = ref.read(languageProvider);
    final result = await showModalBottomSheet<WorkplaceModel>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const AddSecondaryWorkplaceModal(),
    );

    if (result != null && mounted) {
      try {
        await ref.read(profileProvider.notifier).addSecondaryWorkplace(user: user, workplace: result);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(language: lang, ar: 'تمت إضافة مكان العمل.', en: 'Workplace added.')),
        ));
      } catch (e) {
        if (!mounted) return;
        final msg = e is StateError ? e.message : e.toString();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Future<void> _removeSecondaryWorkplace(AppUser user, WorkplaceModel wp) async {
    final lang = ref.read(languageProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          t(language: lang, ar: 'حذف مكان العمل؟', en: 'Remove workplace?'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          t(language: lang, ar: 'إزالة ${wp.name} من الأماكن الإضافية؟', en: 'Remove ${wp.name} from secondary workplaces?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(t(language: lang, ar: 'حذف', en: 'Delete'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(profileProvider.notifier).removeSecondaryWorkplace(user: user, workplaceId: wp.id);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    context.go('/login');
  }

  Widget _readOnlyField({
    required String label,
    required String value,
    required IconData icon,
    required ThemeData theme,
    required ColorScheme cs,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8))),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cs.onSurface.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.onSurface.withValues(alpha: 0.12)),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: cs.onSurface.withValues(alpha: 0.3)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                color: cs.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }

  Future<void> _openRechargeModal(AppUser user) async {
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => RechargeModal(user: user),
    );

    if (result != null && mounted) {
      final lang = ref.read(languageProvider);
      final newBal = (user.walletBalance ?? 0) + result;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          t(language: lang,
            ar: '✅ تم شحن $result جنيه. الرصيد الحالي: $newBal جنيه',
            en: '✅ $result EGP added. Balance: $newBal EGP'),
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  String _categoryLabel(AppUser user, AppLanguage lang) {
    final cat = user.category ?? '';
    final requested = user.requestedCategory;
    if (requested != null) {
      return '⏳ ${t(language: lang, ar: 'قيد المراجعة', en: 'Pending Review')}';
    }
    switch (cat) {
      case 'student':
        return '🎓 ${t(language: lang, ar: 'طالب', en: 'Student')}';
      case 'employee':
        return '💼 ${t(language: lang, ar: 'موظف', en: 'Employee')}';
      case 'doctor':
        return '👨‍⚕️ ${t(language: lang, ar: 'دكتور', en: 'Doctor')}';
      case 'admin':
        return '⚙️ ${t(language: lang, ar: 'أدمن', en: 'Admin')}';
      case 'owner':
        return '👑 ${t(language: lang, ar: 'أونر', en: 'Owner')}';
      case 'visitor':
        return '👤 ${t(language: lang, ar: 'زائر', en: 'Visitor')}';
      default:
        return cat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final ThemeMode currentMode = ref.watch(themeModeProvider);
    final bool isDark = currentMode == ThemeMode.dark;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(profileProvider);
    final userAsync = ref.watch(currentUserProfileProvider);

    return userAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (user) {
        if (user == null) return const SizedBox.shrink();
        _bindProfile(user);

        final secondaryList = ref.read(profileProvider.notifier).parseSecondaryWorkplaces(user);
        final mainWorkplace = user.workplaceId != null
            ? WorkplaceModel(
                id: user.workplaceId!,
                name: user.workplaceName ?? '',
                type: user.workplaceType ?? '',
              )
            : null;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          children: [
            // ── Section Title ──────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${t(language: lang, ar: 'الملف الشخصي', en: 'My Profile')} 👤',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Avatar + Info + Wallet ─────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(18),
              borderRadius: BorderRadius.circular(16),
              borderColor: cs.primary.withValues(alpha: 0.15),
              child: Column(children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _categoryLabel(user, lang),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: user.requestedCategory != null
                                      ? AppColors.yellow
                                      : cs.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.verified, size: 10, color: AppColors.green),
                                const SizedBox(width: 3),
                                Text(
                                  t(language: lang, ar: 'موثّق', en: 'Verified'),
                                  style: const TextStyle(color: AppColors.green, fontSize: 9, fontWeight: FontWeight.w700),
                                ),
                              ]),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          // Wallet row
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.green.withValues(alpha: 0.08),
                                  cs.primary.withValues(alpha: 0.04),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.green.withValues(alpha: 0.2)),
                            ),
                            child: Row(children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t(language: lang, ar: 'رصيد المحفظة 👜', en: 'Wallet 👜'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                      color: cs.onSurface.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${user.walletBalance ?? 0} ${t(language: lang, ar: 'جنيه', en: 'EGP')}',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.green,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () => _openRechargeModal(user),
                                icon: const Icon(Icons.add_circle_outline, size: 16),
                                label: Text(
                                  t(language: lang, ar: 'شحن', en: 'Top Up'),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.green,
                                  backgroundColor: AppColors.green.withValues(alpha: 0.08),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ]),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Avatar
                    AppUserAvatar(
                      photoURL: user.photoURL,
                      name: user.displayName,
                      radius: 34,
                      onUpload: () async {
                        try {
                          final service = ref.read(storageServiceProvider);
                          final image = await service.pickImage();
                          if (image == null) return;
                          final url = await service.uploadAvatar(uid: user.uid, image: image);
                          if (url != null && mounted) {
                            await ref.read(userServiceProvider).updateUser(
                              uid: user.uid,
                              data: <String, dynamic>{'photoURL': url},
                            );
                          }
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      },
                    ),
                  ],
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // ── RFID Card Section ────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(16),
              borderColor: cs.primary.withValues(alpha: 0.12),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: (user.rfidCardUID?.isNotEmpty == true
                        ? AppColors.green
                        : cs.onSurface).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.credit_card,
                    color: user.rfidCardUID?.isNotEmpty == true
                        ? AppColors.green
                        : cs.onSurface.withValues(alpha: 0.4),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(language: lang, ar: 'كارت RFID', en: 'RFID Card'),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      if (user.rfidCardUID?.isNotEmpty == true)
                        Text(
                          user.rfidCardUID!,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            letterSpacing: 1.5,
                            color: cs.primary,
                          ),
                        )
                      else
                        Text(
                          t(language: lang, ar: 'لا يوجد كارت مرتبط', en: 'No card linked'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withValues(alpha: 0.4),
                          ),
                        ),
                    ],
                  ),
                ),
                if (user.rfidCardUID?.isNotEmpty == true)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      t(language: lang, ar: 'مرتبط', en: 'Linked'),
                      style: const TextStyle(color: AppColors.green, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),

            // ── Notification Settings ─────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(16),
              borderColor: cs.primary.withValues(alpha: 0.12),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_outlined, color: Colors.amber, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(language: lang, ar: 'تنبيهات انتهاء الحجز', en: 'Booking Expiry Alerts'),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        t(language: lang, ar: 'تنبيهك قبل انتهاء حجزك بـ 10 دقائق', en: 'Alerts you 10 min before booking expires'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: user.notifConsent != 'denied',
                  onChanged: (val) async {
                    try {
                      await ref.read(userServiceProvider).updateUser(
                        uid: user.uid,
                        data: <String, dynamic>{
                          'notifConsent': val ? 'granted' : 'denied',
                        },
                      );
                    } catch (_) {}
                  },
                  activeColor: AppColors.green,
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // ── Main Workplace Card ────────────────────────────
            if (mainWorkplace != null) ...[
              WorkplaceCard(
                workplace: mainWorkplace,
                isMain: true,
                onChange: () => _changeMainWorkplace(user),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkBg3 : AppColors.lightBg2).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.primary.withValues(alpha: 0.08)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => _changeMainWorkplace(user),
                      child: Text(
                        t(language: lang, ar: 'اختر مكان العمل', en: 'Set Workplace'),
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      t(language: lang, ar: 'لم يتم اختيار مكان عمل', en: 'No workplace set'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Secondary Workplaces ────────────────────────────
            SecondaryWorkplaceList(
              workplaces: secondaryList,
              loading: state.loading,
              onRemove: (wp) => _removeSecondaryWorkplace(user, wp),
              onAdd: () => _addSecondaryWorkplace(user),
            ),
            const SizedBox(height: 12),

            // ── Appearance Settings ──────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(16),
              borderColor: cs.primary.withValues(alpha: 0.12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  t(language: lang, ar: '🎨 المظهر والإعدادات', en: '🎨 Appearance'),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                SettingRow(
                  icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  iconColor: isDark ? AppColors.darkAccent2 : AppColors.lightAccent,
                  label: t(language: lang, ar: 'وضع الإضاءة', en: 'Appearance Mode'),
                  child: Row(children: [
                    ModeChip(
                      label: t(language: lang, ar: '🌙 داكن', en: '🌙 Dark'),
                      selected: isDark,
                      onTap: () => ref.read(themeModeProvider.notifier).state = ThemeMode.dark,
                    ),
                    const SizedBox(width: 8),
                    ModeChip(
                      label: t(language: lang, ar: '☀️ فاتح', en: '☀️ Light'),
                      selected: !isDark,
                      onTap: () => ref.read(themeModeProvider.notifier).state = ThemeMode.light,
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                Divider(color: cs.onSurface.withValues(alpha: 0.06)),
                const SizedBox(height: 10),
                SettingRow(
                  icon: Icons.language_rounded,
                  iconColor: cs.primary,
                  label: t(language: lang, ar: 'اللغة', en: 'Language'),
                  child: Row(children: [
                    ModeChip(
                      label: 'العربية 🇪🇬',
                      selected: lang == AppLanguage.ar,
                      onTap: () => ref.read(languageProvider.notifier).state = AppLanguage.ar,
                    ),
                    const SizedBox(width: 8),
                    ModeChip(
                      label: 'English 🇬🇧',
                      selected: lang == AppLanguage.en,
                      onTap: () => ref.read(languageProvider.notifier).state = AppLanguage.en,
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // ── Edit Profile Form ────────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(16),
              borderColor: cs.primary.withValues(alpha: 0.12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(
                  t(language: lang, ar: '✏️ تعديل البيانات', en: '✏️ Edit Info'),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _fnameController,
                  label: t(language: lang, ar: 'الاسم الأول', en: 'First Name'),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _lnameController,
                  label: t(language: lang, ar: 'الاسم الأخير', en: 'Last Name'),
                ),
                const SizedBox(height: 8),
                // NID (read-only)
                _readOnlyField(
                  label: t(language: lang, ar: 'الرقم القومي', en: 'National ID'),
                  value: user.nid ?? '',
                  icon: Icons.badge_outlined,
                  theme: theme,
                  cs: cs,
                ),
                const SizedBox(height: 8),
                // Email (read-only)
                _readOnlyField(
                  label: t(language: lang, ar: 'البريد الإلكتروني', en: 'Email'),
                  value: user.email ?? '',
                  icon: Icons.email_outlined,
                  theme: theme,
                  cs: cs,
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _phoneController,
                  label: t(language: lang, ar: 'رقم الهاتف', en: 'Phone Number'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _vehicleController,
                  label: t(language: lang, ar: 'رقم لوحة السيارة', en: 'Vehicle Plate'),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: t(language: lang, ar: 'حفظ التغييرات', en: 'Save Changes'),
                  isLoading: state.loading,
                  icon: const Icon(Icons.save_outlined),
                  onPressed: state.loading ? null : () => _saveProfile(user),
                ),
              ]),
            ),
            const SizedBox(height: 14),

            // ── Sign Out ──────────────────────────────────────────
            CustomButton(
              text: t(language: lang, ar: 'تسجيل الخروج', en: 'Sign Out'),
              type: ButtonType.danger,
              icon: const Icon(Icons.logout, size: 18),
              onPressed: _signOut,
            ),
          ],
        );
      },
    );
  }
}

// ─── Sub-modal for changing main workplace ───────────────────────────────────

class _ChangeMainWorkplaceSheet extends ConsumerStatefulWidget {
  const _ChangeMainWorkplaceSheet({this.initialType, this.initialLocation});

  final String? initialType;
  final LocationModel? initialLocation;

  @override
  ConsumerState<_ChangeMainWorkplaceSheet> createState() => _ChangeMainWorkplaceSheetState();
}

class _ChangeMainWorkplaceSheetState extends ConsumerState<_ChangeMainWorkplaceSheet> {
  String? _type;
  LocationModel? _selected;
  List<LocationModel> _locations = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _selected = widget.initialLocation;
    if (_type != null) _loadLocations(_type!);
  }

  Future<void> _loadLocations(String type) async {
    setState(() => _loading = true);
    try {
      final locs = await ref.read(locationServiceProvider).fetchLocationsByType(type);
      if (mounted) setState(() => _locations = locs);
    } catch (_) {
      if (mounted) setState(() => _locations = []);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkText3 : AppColors.lightText3,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t(language: lang, ar: 'تغيير مكان العمل الرئيسي', en: 'Change Main Workplace'),
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 20),
            WorkplaceTypeSelector(
              selected: _type,
              onChanged: (type) {
                setState(() {
                  _type = type;
                  _selected = null;
                });
                if (type != null) _loadLocations(type);
              },
            ),
            const SizedBox(height: 16),
            if (_type != null) ...[
              Text(t(language: lang, ar: 'اختر المكان', en: 'Select Location'),
                style: theme.textTheme.labelLarge?.copyWith(color: mutedColor, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_locations.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(t(language: lang, ar: 'لا توجد أماكن', en: 'No locations'),
                      style: TextStyle(color: mutedColor)),
                  ),
                )
              else
                ..._locations.map((loc) => RadioListTile<LocationModel>(
                  title: Text(loc.name),
                  subtitle: Text('${loc.employeeSlots + loc.visitorSlots} slots'),
                  value: loc,
                  groupValue: _selected,
                  activeColor: accentColor,
                  onChanged: (v) => setState(() => _selected = v),
                )),
              const SizedBox(height: 20),
              CustomButton(
                text: t(language: lang, ar: 'حفظ التغييرات ✅', en: 'Save ✅'),
                onPressed: _selected != null ? () => Navigator.pop(context, _selected) : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
