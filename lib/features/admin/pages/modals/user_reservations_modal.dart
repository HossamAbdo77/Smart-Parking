import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../models/app_user.dart';
import '../../../../models/reservation.dart';
import '../../../../services/firebase_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';

Future<void> showUserReservationsModal(
  BuildContext context,
  WidgetRef ref,
  AppUser user,
  AppLanguage lang,
) async {
  final List<Reservation> reservations =
      await ref.read(adminServiceProvider).fetchUserReservations(user.uid);
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      final theme = Theme.of(ctx);
      final colorScheme = theme.colorScheme;

      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          t(language: lang, ar: '📋 حجوزات ${user.fname ?? user.displayName}',
              en: '📋 ${user.displayName}\'s Bookings'),
          style: theme.textTheme.titleMedium,
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: reservations.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      t(language: lang, ar: 'لا توجد حجوزات.', en: 'No bookings found.'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: reservations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, int i) {
                    final Reservation r = reservations[i];
                    final Color sc = resStatusColor(r.status);
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sc.withValues(alpha: 0.2)),
                      ),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Text('🅿️ ${r.slotId.split('_').last}',
                                  style: theme.textTheme.titleSmall),
                              const SizedBox(width: 6),
                              AppBadge(label: r.status, color: sc),
                            ]),
                            const SizedBox(height: 2),
                            Text(r.locationName ?? '-', style: theme.textTheme.bodySmall),
                            const SizedBox(height: 2),
                            Text(fmtDate(r.startTime), style: theme.textTheme.labelSmall),
                            if (r.endTime != null)
                              Text(fmtDate(r.endTime!), style: theme.textTheme.labelSmall),
                            Text('${r.cost} EGP · ${r.payment}', style: theme.textTheme.labelSmall),
                          ]),
                        ),
                        if (r.status == 'active')
                          IconButton(
                            icon: const Icon(Icons.cancel_outlined, color: AppColors.red, size: 20),
                            onPressed: () async {
                              try {
                                await ref.read(adminControllerProvider.notifier).cancelReservation(r.id);
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                showUserReservationsModal(context, ref, user, lang);
                              } catch (e) {
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(e.toString())));
                              }
                            },
                          ),
                      ]),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t(language: lang, ar: 'إغلاق', en: 'Close')),
          ),
        ],
      );
    },
  );
}
