import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';

class WorkplaceTypeSelector extends ConsumerWidget {
  const WorkplaceTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.includeAll = false,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;
  final bool includeAll;

  static const _types = <_TypeOption>[
    _TypeOption('university', '🎓'),
    _TypeOption('bank', '🏦'),
    _TypeOption('mall', '🛍️'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    final labels = {
      'university': t(language: lang, ar: 'جامعة', en: 'University'),
      'bank': t(language: lang, ar: 'بنك', en: 'Bank'),
      'mall': t(language: lang, ar: 'مول', en: 'Mall'),
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (includeAll)
          _buildChip(
            label: t(language: lang, ar: 'الكل', en: 'All'),
            emoji: '🌐',
            isSelected: selected == null,
            accentColor: accentColor,
            onTap: () => onChanged(null),
          ),
        ..._types.map((type) => _buildChip(
          label: labels[type.value]!,
          emoji: type.emoji,
          isSelected: selected == type.value,
          accentColor: accentColor,
          onTap: () => onChanged(type.value),
        )),
      ],
    );
  }

  Widget _buildChip({
    required String label,
    required String emoji,
    required bool isSelected,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? accentColor.withValues(alpha: 0.5)
                : accentColor.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? accentColor : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeOption {
  final String value;
  final String emoji;
  const _TypeOption(this.value, this.emoji);
}
