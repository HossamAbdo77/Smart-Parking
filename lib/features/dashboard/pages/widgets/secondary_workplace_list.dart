import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../profile/models/workplace_model.dart';
import 'workplace_card.dart';

class SecondaryWorkplaceList extends ConsumerWidget {
  const SecondaryWorkplaceList({
    super.key,
    required this.workplaces,
    required this.onRemove,
    required this.onAdd,
    this.loading = false,
  });

  final List<WorkplaceModel> workplaces;
  final void Function(WorkplaceModel) onRemove;
  final VoidCallback onAdd;
  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(16),
      borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!loading)
                InkWell(
                  onTap: onAdd,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, size: 14, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          t(language: lang, ar: 'إضافة', en: 'Add'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Text(
                t(language: lang, ar: '📌 أماكن عمل إضافية', en: '📌 Secondary Workplaces'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (workplaces.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  t(language: lang, ar: 'لا توجد أماكن عمل إضافية', en: 'No secondary workplaces'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            )
          else
            ...workplaces.map((wp) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WorkplaceCard(
                workplace: wp,
                onDelete: () => onRemove(wp),
              ),
            )),
        ],
      ),
    );
  }
}
