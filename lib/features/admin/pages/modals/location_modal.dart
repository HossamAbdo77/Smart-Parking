import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/location_model.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';

Future<void> showLocationModal(
  BuildContext context,
  WidgetRef ref,
  AppLanguage lang, {
  LocationModel? location,
}) async {
  final nameCtrl = TextEditingController(text: location?.name ?? '');
  final empCtrl =
      TextEditingController(text: '${location?.employeeSlots ?? 10}');
  final stuCtrl =
      TextEditingController(text: '${location?.studentSlots ?? 20}');
  final visCtrl =
      TextEditingController(text: '${location?.visitorSlots ?? 15}');
  String type = location?.type ?? 'bank';

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, ss) {
        final theme = Theme.of(ctx2);
        final bool isUniversity = type == 'university';

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            location == null
                ? t(language: lang, ar: 'إضافة مكان جديد 📍', en: 'Add Location 📍')
                : t(language: lang, ar: 'تعديل موقع', en: 'Edit Location'),
            style: theme.textTheme.titleMedium,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: nameCtrl,
                  label: t(language: lang, ar: 'اسم المكان', en: 'Location Name'),
                  isRequired: true,
                ),
                const SizedBox(height: 10),
                Row(children: [
                  for (final entry in <Map<String, String>>[
                    {'v': 'bank', 'l': '🏦 بنك'},
                    {'v': 'university', 'l': '🎓 جامعة'},
                    {'v': 'mall', 'l': '🛍️ مول'},
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TypeChip(
                          label: entry['l']!,
                          selected: type == entry['v'],
                          onTap: () => ss(() => type = entry['v']!),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),

                // Employee slots
                CustomTextField(
                  controller: empCtrl,
                  label: t(language: lang, ar: 'مواقف الموظفين', en: 'Employee Slots'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),

                // Student slots — visible only for universities (matching knowyourspot)
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: isUniversity
                      ? Column(children: [
                          CustomTextField(
                            controller: stuCtrl,
                            label: t(language: lang, ar: 'مواقف الطلاب', en: 'Student Slots'),
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 8),
                        ])
                      : const SizedBox.shrink(),
                ),

                // Visitor slots
                CustomTextField(
                  controller: visCtrl,
                  label: t(language: lang, ar: 'مواقف الزوار', en: 'Visitor Slots'),
                  keyboardType: TextInputType.number,
                ),

                // Hint (matching knowyourspot)
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.green.withValues(alpha: 0.06),
                    border: Border.all(color: AppColors.green.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    isUniversity
                        ? t(language: lang,
                            ar: '💡 الموظفون المنتسبون يرون مواقف الموظفين — الطلاب المنتسبون يرون مواقف الطلاب — الباقون يرون مواقف الزوار.',
                            en: '💡 Affiliated employees see employee spots — affiliated students see student spots — others see visitor spots.')
                        : t(language: lang,
                            ar: '💡 الموظفون المنتسبون لهذا المكان يرون مواقف الموظفين — الباقون يرون مواقف الزوار.',
                            en: '💡 Affiliated employees see employee spots — others see visitor spots.'),
                    style: TextStyle(color: AppColors.green, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx2),
              child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
            ),
            FilledButton(
              onPressed: () async {
                final int? emp = int.tryParse(empCtrl.text.trim());
                final int? stu = isUniversity ? int.tryParse(stuCtrl.text.trim()) : 0;
                final int? vis = int.tryParse(visCtrl.text.trim());
                if (nameCtrl.text.trim().isEmpty || emp == null || vis == null) return;
                Navigator.pop(ctx2);
                try {
                  await ref.read(adminControllerProvider.notifier).saveLocation(
                    id: location?.id,
                    name: nameCtrl.text.trim(),
                    type: type,
                    employeeSlots: emp,
                    visitorSlots: vis,
                    studentSlots: stu ?? 0,
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.darkAccent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t(language: lang, ar: '💾 حفظ', en: '💾 Save'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        );
      },
    ),
  );
  nameCtrl.dispose();
  empCtrl.dispose();
  stuCtrl.dispose();
  visCtrl.dispose();
}
