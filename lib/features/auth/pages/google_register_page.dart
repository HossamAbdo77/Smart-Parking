import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_car_autocomplete.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/egyptian_plate_input.dart';
import '../../../models/location_model.dart';
import '../../../services/app_data_providers.dart';
import '../../../services/firebase_providers.dart';
import '../controllers/auth_controller.dart';

class GoogleRegisterPage extends ConsumerStatefulWidget {
  const GoogleRegisterPage({
    super.key,
    required this.uid,
    this.email,
    this.fname,
    this.lname,
  });

  final String uid;
  final String? email;
  final String? fname;
  final String? lname;

  @override
  ConsumerState<GoogleRegisterPage> createState() => _GoogleRegisterPageState();
}

class _GoogleRegisterPageState extends ConsumerState<GoogleRegisterPage> {
  final _fname = TextEditingController();
  final _lname = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _sid = TextEditingController();
  final _nid = TextEditingController();
  final _vehicle = TextEditingController();
  final _carModel = TextEditingController();
  final _carColor = TextEditingController();
  final _pass = TextEditingController();
  final _passConfirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _category = 'student';
  String? _workplaceType;
  LocationModel? _workplace;

  @override
  void initState() {
    super.initState();
    _fname.text = widget.fname ?? '';
    _lname.text = widget.lname ?? '';
    _email.text = widget.email ?? '';
  }

  @override
  void dispose() {
    _fname.dispose();
    _lname.dispose();
    _email.dispose();
    _phone.dispose();
    _sid.dispose();
    _nid.dispose();
    _vehicle.dispose();
    _carModel.dispose();
    _carColor.dispose();
    _pass.dispose();
    _passConfirm.dispose();
    super.dispose();
  }

  List<LocationModel> _filteredLocations(List<LocationModel> all) {
    final type = _category == 'student' ? 'university' : _workplaceType;
    if (type == null) return <LocationModel>[];
    return all.where((loc) => loc.type == type).toList();
  }

  Future<void> _submit() async {
    final lang = ref.read(languageProvider);

    if (!_formKey.currentState!.validate()) return;

    if (_category != 'visitor' && _workplace == null) {
      _showSnack(t(language: lang, ar: 'اختر موقعك أولاً.', en: 'Please select your location.'));
      return;
    }

    try {
      await ref.read(firebaseAuthProvider).currentUser?.updatePassword(_pass.text);

      await ref.read(authControllerProvider.notifier).completeGoogleRegistration(
        uid: widget.uid,
        fname: _fname.text.trim(),
        lname: _lname.text.trim(),
        email: widget.email ?? '',
        phone: _phone.text.trim(),
        nid: _nid.text.trim(),
        sid: _sid.text.trim(),
        category: _category,
        workplaceType: _workplace?.type,
        workplaceId: _workplace?.id,
        workplaceName: _workplace?.name,
        vehicle: _vehicle.text.trim(),
        carModel: _carModel.text.trim(),
        carColor: _carColor.text.trim(),
      );
      if (!mounted) return;
      context.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final locationsAsync = ref.watch(locationsProvider);
    final loading = ref.watch(authControllerProvider).isLoading;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;
    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;

    return Scaffold(
      body: Container(
        color: bgColor,
        child: locationsAsync.when(
          data: (allLocations) {
            final filteredLocations = _filteredLocations(allLocations);
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        GestureDetector(
                          onTap: () {
                            ref.read(authServiceProvider).signOut();
                            context.go('/login');
                          },
                          child: Container(
                            width: 38, height: 38,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                            ),
                            child: Icon(Icons.arrow_back_ios_new_rounded,
                              size: 16, color: textColor.withValues(alpha: 0.7)),
                          ),
                        ),
                        const Spacer(),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/2.png',
                            width: 32, height: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('KYS', style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900, letterSpacing: 2, color: textColor)),
                      ]),
                      const SizedBox(height: 20),
                      Text(
                        t(language: lang, ar: 'أكمل التسجيل', en: 'Complete Registration'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900, color: textColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t(language: lang, ar: 'أدخل بياناتك لإكمال الحساب', en: 'Enter your details to complete account'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: mutedColor),
                      ),
                      const SizedBox(height: 24),

                      CustomTextField(
                        controller: _fname,
                        label: t(language: lang, ar: 'الاسم الأول *', en: 'First Name *'),
                        prefixIcon: Icon(Icons.person_outline, color: accentColor, size: 20),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? t(language: lang, ar: 'الاسم الأول مطلوب', en: 'First name is required')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      CustomTextField(
                        controller: _lname,
                        label: t(language: lang, ar: 'الاسم الأخير *', en: 'Last Name *'),
                        prefixIcon: Icon(Icons.person_outline, color: accentColor, size: 20),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? t(language: lang, ar: 'الاسم الأخير مطلوب', en: 'Last name is required')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      CustomTextField(
                        controller: _email,
                        label: t(language: lang, ar: 'البريد الإلكتروني', en: 'Email'),
                        prefixIcon: Icon(Icons.email_outlined, color: accentColor, size: 20),
                      ),
                      const SizedBox(height: 10),
                      CustomTextField(
                        controller: _phone,
                        label: t(language: lang, ar: 'رقم الهاتف *', en: 'Phone *'),
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icon(Icons.phone_outlined, color: accentColor, size: 20),
                        validator: (v) {
                          if (v?.trim().isEmpty ?? true) {
                            return t(language: lang, ar: 'رقم الهاتف مطلوب', en: 'Phone is required');
                          }
                          if (!RegExp(r'^01[0-9]{9}$').hasMatch(v!.trim())) {
                            return t(language: lang, ar: 'رقم غير صالح — ابدأ بـ 01', en: 'Invalid — must start with 01');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      Text(
                        t(language: lang, ar: 'اختر فئتك', en: 'Choose your category'),
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: textColor),
                        textAlign: TextAlign.end,
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        _CategoryCard(
                          emoji: '🎓',
                          label: t(language: lang, ar: 'طالب', en: 'Student'),
                          selected: _category == 'student',
                          onTap: () => setState(() {
                            _category = 'student';
                            _workplaceType = 'university';
                            _workplace = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _CategoryCard(
                          emoji: '💼',
                          label: t(language: lang, ar: 'موظف', en: 'Employee'),
                          selected: _category == 'employee',
                          onTap: () => setState(() {
                            _category = 'employee';
                            _workplaceType = null;
                            _workplace = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _CategoryCard(
                          emoji: '🚗',
                          label: t(language: lang, ar: 'زائر', en: 'Visitor'),
                          selected: _category == 'visitor',
                          onTap: () => setState(() {
                            _category = 'visitor';
                            _workplaceType = null;
                            _workplace = null;
                          }),
                        ),
                      ]),
                      const SizedBox(height: 16),

                      if (_category == 'employee') ...[
                        Text(
                          t(language: lang, ar: 'نوع جهة العمل', en: 'Workplace type'),
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: textColor),
                          textAlign: TextAlign.end,
                        ),
                        const SizedBox(height: 10),
                        Row(children: [
                          _CategoryCard(
                            emoji: '🏦',
                            label: t(language: lang, ar: 'بنك', en: 'Bank'),
                            selected: _workplaceType == 'bank',
                            onTap: () => setState(() { _workplaceType = 'bank'; _workplace = null; }),
                          ),
                          const SizedBox(width: 8),
                          _CategoryCard(
                            emoji: '🎓',
                            label: t(language: lang, ar: 'جامعة', en: 'University'),
                            selected: _workplaceType == 'university',
                            onTap: () => setState(() { _workplaceType = 'university'; _workplace = null; }),
                          ),
                          const SizedBox(width: 8),
                          _CategoryCard(
                            emoji: '🛍️',
                            label: t(language: lang, ar: 'مول', en: 'Mall'),
                            selected: _workplaceType == 'mall',
                            onTap: () => setState(() { _workplaceType = 'mall'; _workplace = null; }),
                          ),
                        ]),
                        const SizedBox(height: 16),
                      ],

                      if (_category != 'visitor') ...[
                        Text(
                          t(language: lang,
                            ar: _category == 'student' ? 'اختر جامعتك' : 'اختر المكان',
                            en: _category == 'student' ? 'Select your university' : 'Select location'),
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: textColor),
                          textAlign: TextAlign.end,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<LocationModel>(
                              isExpanded: true,
                              value: _workplace,
                              hint: Text(
                                t(language: lang, ar: 'اختار...', en: 'Select...'),
                                style: TextStyle(color: mutedColor),
                              ),
                              items: filteredLocations.map((loc) =>
                                DropdownMenuItem<LocationModel>(
                                  value: loc,
                                  child: Text(loc.name, style: TextStyle(color: textColor)),
                                )).toList(),
                              onChanged: (v) => setState(() => _workplace = v),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      CustomTextField(
                        controller: _sid,
                        label: t(language: lang,
                          ar: 'رقم الطالب / الموظف *', en: 'Student / Emp. ID *'),
                        prefixIcon: Icon(Icons.badge_outlined, color: accentColor, size: 20),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? t(language: lang, ar: 'هذا الحقل مطلوب', en: 'This field is required')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      CustomTextField(
                        controller: _nid,
                        label: t(language: lang, ar: 'الرقم القومي *', en: 'National ID *'),
                        keyboardType: TextInputType.number,
                        prefixIcon: Icon(Icons.credit_card_outlined, color: accentColor, size: 20),
                        validator: (v) {
                          if (v?.trim().isEmpty ?? true) {
                            return t(language: lang, ar: 'الرقم القومي مطلوب', en: 'National ID is required');
                          }
                          if (v!.trim().length != 14) {
                            return t(language: lang, ar: 'الرقم القومي 14 رقم', en: 'Must be 14 digits');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      EgyptianPlateInput(
                        onChanged: (value) => _vehicle.text = value,
                        initialValue: _vehicle.text,
                      ),
                      const SizedBox(height: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t(language: lang, ar: 'لون السيارة', en: 'Car Color'),
                            style: theme.textTheme.labelMedium?.copyWith(color: mutedColor),
                          ),
                          const SizedBox(height: 8),
                          _CarColorSelector(colorController: _carColor),
                        ],
                      ),
                      const SizedBox(height: 10),
                      CarAutocomplete(
                        controller: _carModel,
                        label: t(language: lang, ar: 'موديل السيارة', en: 'Car Model'),
                        hint: t(language: lang, ar: 'اختياري', en: 'optional'),
                      ),
                      const SizedBox(height: 24),

                      Text(
                        t(language: lang, ar: 'كلمة المرور', en: 'Password'),
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: textColor),
                        textAlign: TextAlign.end,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t(language: lang, ar: 'عشان تقدر تسجل دخول بالإيميل برضو', en: 'To sign in with email too'),
                        style: theme.textTheme.bodySmall?.copyWith(color: mutedColor),
                        textAlign: TextAlign.end,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pass,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: t(language: lang, ar: 'كلمة المرور', en: 'Password'),
                          prefixIcon: Icon(Icons.lock_outline, color: accentColor, size: 20),
                          filled: true,
                          fillColor: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        validator: (v) {
                          if (v?.isEmpty ?? true) {
                            return t(language: lang, ar: 'كلمة المرور مطلوبة', en: 'Password is required');
                          }
                          if (v!.length < 8) {
                            return t(language: lang, ar: '8 أحرف على الأقل', en: 'At least 8 characters');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _passConfirm,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: t(language: lang, ar: 'تأكيد كلمة المرور', en: 'Confirm Password'),
                          prefixIcon: Icon(Icons.lock_outline, color: accentColor, size: 20),
                          filled: true,
                          fillColor: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        validator: (v) {
                          if (v?.isEmpty ?? true) {
                            return t(language: lang, ar: 'تأكيد كلمة المرور مطلوب', en: 'Confirm password is required');
                          }
                          if (v != _pass.text) {
                            return t(language: lang, ar: 'كلمتا المرور غير متطابقتين', en: 'Passwords do not match');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      CustomButton(
                        text: t(language: lang, ar: 'إتمام التسجيل 🎉', en: 'Complete Registration 🎉'),
                        isLoading: loading,
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        onPressed: loading ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ),
    );
  }
}

class _CarColorSelector extends StatelessWidget {
  const _CarColorSelector({required this.colorController});

  final TextEditingController colorController;

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      const Color(0xFF1A1A1A),
      const Color(0xFFFFFFFF),
      const Color(0xFFCCCCCC),
      const Color(0xFF6B6B6B),
      const Color(0xFFD4A030),
      const Color(0xFFB76E2C),
      const Color(0xFFCC0000),
      const Color(0xFF0000CC),
      const Color(0xFF006600),
      const Color(0xFFCC6600),
      const Color(0xFF6600CC),
      const Color(0xFFCC0066),
    ];

    final colorNames = {
      const Color(0xFF1A1A1A): 'أسود',
      const Color(0xFFFFFFFF): 'أبيض',
      const Color(0xFFCCCCCC): 'فضي',
      const Color(0xFF6B6B6B): 'رمادي',
      const Color(0xFFD4A030): 'ذهبي',
      const Color(0xFFB76E2C): 'برونزي',
      const Color(0xFFCC0000): 'أحمر',
      const Color(0xFF0000CC): 'أزرق',
      const Color(0xFF006600): 'أخضر',
      const Color(0xFFCC6600): 'برتقالي',
      const Color(0xFF6600CC): 'بنفسجي',
      const Color(0xFFCC0066): 'وردي',
    };

    final currentText = colorController.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 10, runSpacing: 10, children: colors.map((color) {
          final isSelected = currentText == (colorNames[color] ?? '').toLowerCase() ||
              currentText == color.toARGB32().toRadixString(16);
          return GestureDetector(
            onTap: () {
              colorController.text = colorNames[color] ?? '';
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: color == const Color(0xFFFFFFFF)
                      ? Colors.grey.withValues(alpha: 0.4)
                      : color.withValues(alpha: 0.8),
                  width: 2,
                ),
                boxShadow: isSelected
                    ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 1)]
                    : null,
              ),
              child: isSelected
                  ? const Center(child: Icon(Icons.check, size: 16, color: Colors.white))
                  : null,
            ),
          );
        }).toList()),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected
              ? accentColor.withValues(alpha: 0.1)
              : (isDark ? AppColors.darkBg3 : AppColors.lightBg2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                ? accentColor
                : (isDark ? AppColors.darkText3 : AppColors.lightText3).withValues(alpha: 0.1),
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected
              ? [BoxShadow(color: accentColor.withValues(alpha: 0.1), blurRadius: 8)]
              : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? accentColor : (isDark ? AppColors.darkText2 : AppColors.lightText2).withValues(alpha: 0.65),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
