import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../models/location_model.dart';
import '../../../../services/app_data_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';
import '../modals/location_modal.dart';

class LocationsTab extends ConsumerWidget {
  const LocationsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final locationsAsync = ref.watch(locationsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Row(children: [
          CustomButton(
            text: t(language: lang, ar: '+ إضافة مكان', en: '+ Add Location'),
            isFullWidth: false,
            onPressed: () => showLocationModal(context, ref, lang),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: locationsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (locations) {
            if (locations.isEmpty) {
              return ListView(children: [
                EmptyState(
                  emoji: '📍',
                  message: t(language: lang,
                      ar: 'لا توجد مواقع مضافة بعد.',
                      en: 'No locations added yet.'),
                ),
              ]);
            }
            return RefreshIndicator(
              onRefresh: () async { ref.invalidate(locationsProvider); },
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: locations.length,
                itemBuilder: (_, int i) {
                  final LocationModel loc = locations[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.12)),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(children: [
                                AppBadge(label: loc.type, color: colorScheme.primary),
                                const SizedBox(width: 6),
                                Text('${loc.employeeSlots + loc.visitorSlots} slots',
                                    style: theme.textTheme.labelSmall),
                              ]),
                              Text(loc.name,
                                  style: theme.textTheme.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(children: [
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final confirmed = await _confirmDelete(context, lang);
                                    if (!confirmed) return;
                                    try {
                                      await ref.read(adminControllerProvider.notifier)
                                          .deleteLocation(loc.id);
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(content: Text(e.toString())));
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: Text(t(language: lang, ar: 'حذف', en: 'Delete')),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.red,
                                    side: const BorderSide(color: AppColors.red),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  onPressed: () => showLocationModal(context, ref, lang, location: loc),
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  label: Text(t(language: lang, ar: 'تعديل', en: 'Edit')),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.darkAccent.withValues(alpha: 0.15),
                                    foregroundColor: AppColors.darkAccent,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ]),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text('${t(language: lang, ar: 'موظفون', en: 'Employees')}: ${loc.employeeSlots}',
                                    style: theme.textTheme.bodySmall),
                                if (loc.isUniversity)
                                  Text('${t(language: lang, ar: 'طلاب', en: 'Students')}: ${loc.studentSlots}',
                                    style: theme.textTheme.bodySmall),
                                Text('${t(language: lang, ar: 'زوار', en: 'Visitors')}: ${loc.visitorSlots}',
                                    style: theme.textTheme.bodySmall),
                              ]),
                            ],
                          ),
                        ]),
                  );
                },
              ),
            );
          },
        ),
      ),
    ]);
  }

  Future<bool> _confirmDelete(BuildContext context, AppLanguage lang) async {
    final theme = Theme.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.red),
              const SizedBox(width: 8),
              Text(t(language: lang, ar: 'تأكيد الحذف', en: 'Confirm Delete'),
                  style: theme.textTheme.titleMedium?.copyWith(color: AppColors.red)),
            ]),
            content: Text(t(language: lang,
                ar: 'سيتم حذف الموقع نهائياً. متابعة؟',
                en: 'Location will be permanently deleted. Continue?')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(t(language: lang, ar: '🗑 حذف', en: '🗑 Delete'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ) ??
        false;
  }
}
