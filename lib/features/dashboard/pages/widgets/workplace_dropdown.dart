import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../models/location_model.dart';

class WorkplaceDropdown extends StatelessWidget {
  const WorkplaceDropdown({
    super.key,
    required this.locations,
    required this.value,
    required this.onChanged,
    required this.hint,
  });

  final List<LocationModel> locations;
  final LocationModel? value;
  final ValueChanged<LocationModel?> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      borderRadius: BorderRadius.circular(14),
      borderColor: accentColor.withValues(alpha: 0.25),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<LocationModel>(
          isExpanded: true,
          value: value,
          hint: Text(hint, style: TextStyle(color: isDark ? AppColors.darkText2 : AppColors.lightText2)),
          items: locations.map((loc) => DropdownMenuItem<LocationModel>(
            value: loc,
            child: Text(loc.name),
          )).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
