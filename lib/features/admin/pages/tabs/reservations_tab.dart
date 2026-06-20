import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/reservation.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';

class ReservationsTab extends ConsumerStatefulWidget {
  const ReservationsTab({super.key});

  @override
  ConsumerState<ReservationsTab> createState() => _ReservationsTabState();
}

class _ReservationsTabState extends ConsumerState<ReservationsTab> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resAsync = ref.watch(adminReservationsProvider);
    final usersAsync = ref.watch(adminUsersProvider);

    final userMap = usersAsync.whenOrNull(
      data: (users) => {for (final u in users) u.uid: u.displayName},
    ) ?? <String, String>{};

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: CustomTextField(
          controller: _searchCtrl,
          label: t(language: lang,
              ar: 'بحث حجز (مكان / مستخدم / موقع)', en: 'Search bookings'),
          prefixIcon: const Icon(Icons.search, size: 18),
          onChanged: (_) => setState(() {}),
        ),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: resAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (reservations) {
            final String q = _searchCtrl.text.trim().toLowerCase();
            final List<Reservation> filtered = q.isEmpty
                ? reservations
                : reservations.where((r) =>
                    r.slotId.toLowerCase().contains(q) ||
                    r.userId.toLowerCase().contains(q) ||
                    (r.locationName ?? '').toLowerCase().contains(q)).toList();

            return RefreshIndicator(
              onRefresh: () async { ref.invalidate(adminReservationsProvider); },
              child: filtered.isEmpty
                  ? ListView(children: [
                      EmptyState(
                        emoji: '📋',
                        message: t(language: lang,
                            ar: 'لا توجد حجوزات.', en: 'No bookings found.'),
                      ),
                    ])
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      itemBuilder: (_, int i) {
                        final Reservation r = filtered[i];
                        final Color sc = resStatusColor(r.status);
                        final String userName = userMap[r.userId] ?? r.userId;
                        final String typeStr = t(language: lang,
                            ar: r.type == 'open' ? 'مفتوح' : 'محدد',
                            en: r.type == 'open' ? 'Open' : 'Fixed');
                        final String payStr = t(language: lang,
                            ar: r.payment == 'cash' ? 'كاش' : 'محفظة',
                            en: r.payment == 'cash' ? 'Cash' : 'Wallet');
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sc.withValues(alpha: 0.2)),
                          ),
                          child: Column(children: [
                            Row(children: [
                              Text('🅿️ ${r.slotId.split('_').last}',
                                  style: theme.textTheme.titleSmall),
                              const SizedBox(width: 6),
                              AppBadge(label: r.status, color: sc),
                              const Spacer(),
                              if (r.status == 'active')
                                SizedBox(
                                  width: 28, height: 28,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.cancel_outlined,
                                        color: AppColors.red, size: 18),
                                    onPressed: () async {
                                      try {
                                        await ref.read(adminControllerProvider.notifier)
                                            .cancelReservation(r.id);
                                        ref.invalidate(adminReservationsProvider);
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(e.toString())));
                                      }
                                    },
                                  ),
                                ),
                            ]),
                            const SizedBox(height: 6),
                            Row(children: [
                              Icon(Icons.person_outline, size: 15,
                                  color: colorScheme.onSurface.withValues(alpha: 0.5)),
                              const SizedBox(width: 4),
                              Text(userName,
                                  style: theme.textTheme.bodySmall),
                              const Spacer(),
                              Text('${r.cost} EGP',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: theme.colorScheme.primary)),
                            ]),
                            const SizedBox(height: 4),
                            Row(children: [
                              Icon(Icons.location_on_outlined, size: 15,
                                  color: colorScheme.onSurface.withValues(alpha: 0.5)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(r.locationName ?? '-',
                                    style: theme.textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              Text(fmtDate(r.startTime),
                                  style: theme.textTheme.labelSmall),
                            ]),
                            const SizedBox(height: 4),
                            Row(children: [
                              AppBadge(
                                label: typeStr,
                                color: r.type == 'open'
                                    ? theme.colorScheme.primary
                                    : AppColors.orange,
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.payment_outlined, size: 13,
                                  color: colorScheme.onSurface.withValues(alpha: 0.5)),
                              const SizedBox(width: 3),
                              Text(payStr,
                                  style: theme.textTheme.labelSmall),
                            ]),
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
}
