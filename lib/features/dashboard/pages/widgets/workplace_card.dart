import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../profile/models/workplace_model.dart';

class WorkplaceCard extends ConsumerWidget {
  const WorkplaceCard({
    super.key,
    required this.workplace,
    this.isMain = false,
    this.onChange,
    this.onDelete,
  });

  final WorkplaceModel workplace;
  final bool isMain;
  final VoidCallback? onChange;
  final VoidCallback? onDelete;

  String get _typeEmoji {
    switch (workplace.type) {
      case 'university': return '🎓';
      case 'bank': return '🏦';
      case 'mall': return '🛍️';
      default: return '📍';
    }
  }

  String _typeLabel(AppLanguage lang) {
    switch (workplace.type) {
      case 'university': return t(language: lang, ar: 'جامعة', en: 'University');
      case 'bank': return t(language: lang, ar: 'بنك', en: 'Bank');
      case 'mall': return t(language: lang, ar: 'مول', en: 'Mall');
      default: return workplace.type;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: BorderRadius.circular(14),
      borderColor: isMain
          ? AppColors.darkAccent.withValues(alpha: 0.3)
          : theme.colorScheme.primary.withValues(alpha: 0.12),
      child: Row(
        children: [
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 20),
              color: AppColors.red,
              onPressed: onDelete,
            ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (isMain ? AppColors.darkAccent : theme.colorScheme.primary)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(_typeEmoji, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isMain)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        margin: const EdgeInsets.only(left: 8),
                        decoration: BoxDecoration(
                          color: AppColors.darkAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          t(language: lang, ar: 'الرئيسي', en: 'Main'),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkAccent,
                          ),
                        ),
                      ),
                    Text(
                      workplace.name,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                      textAlign: TextAlign.end,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _typeLabel(lang),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkText2 : AppColors.lightText2,
                  ),
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
