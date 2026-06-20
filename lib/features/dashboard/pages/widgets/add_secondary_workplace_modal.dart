import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/shimmer_card.dart';
import '../../../../models/location_model.dart';
import '../../../../services/firebase_providers.dart';
import '../../profile/models/workplace_model.dart';
import 'workplace_type_selector.dart';

class AddSecondaryWorkplaceModal extends ConsumerStatefulWidget {
  const AddSecondaryWorkplaceModal({super.key});

  @override
  ConsumerState<AddSecondaryWorkplaceModal> createState() => _AddSecondaryWorkplaceModalState();
}

class _AddSecondaryWorkplaceModalState extends ConsumerState<AddSecondaryWorkplaceModal> {
  String? _selectedType;
  LocationModel? _selectedLocation;
  List<LocationModel> _locations = [];
  bool _loadingLocations = false;

  Future<void> _loadLocations(String type) async {
    setState(() {
      _selectedType = type;
      _selectedLocation = null;
      _loadingLocations = true;
    });
    try {
      final locs = await ref.read(locationServiceProvider).fetchLocationsByType(type);
      if (mounted) setState(() => _locations = locs);
    } catch (_) {
      if (mounted) setState(() => _locations = []);
    }
    if (mounted) setState(() => _loadingLocations = false);
  }

  void _confirm() {
    if (_selectedLocation == null) return;
    final wp = WorkplaceModel(
      id: _selectedLocation!.id,
      name: _selectedLocation!.name,
      type: _selectedLocation!.type,
    );
    Navigator.pop(context, wp);
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor = isDark ? AppColors.darkText2 : AppColors.lightText2;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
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
            // Title
            Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.darkAccent, AppColors.darkAccentD],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: Text('📍', style: TextStyle(fontSize: 20))),
              ),
              const SizedBox(width: 12),
              Text(
                t(language: lang, ar: 'إضافة مكان عمل', en: 'Add Workplace'),
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: textColor),
              ),
            ]),
            const SizedBox(height: 24),
            // Type selector
            Text(
              t(language: lang, ar: 'اختر النوع', en: 'Select Type'),
              style: theme.textTheme.labelLarge?.copyWith(color: mutedColor, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            WorkplaceTypeSelector(
              selected: _selectedType,
              onChanged: (type) {
                if (type != null) _loadLocations(type);
              },
            ),
            const SizedBox(height: 20),
            // Locations list
            if (_selectedType != null) ...[
              Text(
                t(language: lang, ar: 'اختر المكان', en: 'Select Location'),
                style: theme.textTheme.labelLarge?.copyWith(color: mutedColor, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (_loadingLocations)
                ...List.generate(3, (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: ShimmerCard(height: 56, width: double.infinity),
                ))
              else if (_locations.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: Text(
                      t(language: lang, ar: 'لا توجد أماكن متاحة', en: 'No locations found'),
                      style: TextStyle(color: mutedColor),
                    ),
                  ),
                )
              else
                ..._locations.map((loc) => GestureDetector(
                  onTap: () => setState(() => _selectedLocation = loc),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: _selectedLocation?.id == loc.id
                          ? accentColor.withValues(alpha: 0.1)
                          : (isDark ? AppColors.darkBg3 : AppColors.lightBg2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedLocation?.id == loc.id
                            ? accentColor
                            : accentColor.withValues(alpha: 0.12),
                        width: _selectedLocation?.id == loc.id ? 1.8 : 1,
                      ),
                    ),
                    child: Row(children: [
                      const Icon(Icons.check_circle, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(loc.name,
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                            Text('${loc.employeeSlots + loc.visitorSlots} slots',
                              style: theme.textTheme.bodySmall?.copyWith(color: mutedColor)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(loc.type,
                          style: TextStyle(color: accentColor, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                )),
              const SizedBox(height: 20),
              CustomButton(
                text: t(language: lang, ar: 'إضافة ✅', en: 'Add ✅'),
                onPressed: _selectedLocation != null ? _confirm : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
