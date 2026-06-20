import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/app_user.dart';
import '../../../../services/app_data_providers.dart';
import '../../controllers/admin_controller.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';

class WalletsTab extends ConsumerStatefulWidget {
  const WalletsTab({super.key});

  @override
  ConsumerState<WalletsTab> createState() => _WalletsTabState();
}

class _WalletsTabState extends ConsumerState<WalletsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  bool _add = true;
  AppUser? _target;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final users = ref.watch(adminUsersProvider).valueOrNull ?? [];

    final String q = _searchCtrl.text.trim().toLowerCase();
    final List<AppUser> filtered = q.isEmpty
        ? users
        : users.where((u) {
            return u.displayName.toLowerCase().contains(q) ||
                (u.nid ?? '').contains(q);
          }).toList();

    return Column(children: [
      Expanded(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminUsersProvider);
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length + 1,
            itemBuilder: (_, int i) {
              if (i == 0) {
                return Column(children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            t(language: lang,
                                ar: '💳 شحن / خصم رصيد',
                                en: '💳 Wallet Operation'),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _searchCtrl,
                            label: t(language: lang,
                                ar: 'بحث بالاسم أو الرقم القومي',
                                en: 'Search by name or NID'),
                            prefixIcon: const Icon(Icons.search, size: 18),
                            onChanged: (_) => setState(() {}),
                          ),
                          if (_target != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: colorScheme.primary.withValues(alpha: 0.3)),
                              ),
                              child: Row(children: [
                                Icon(Icons.check_circle,
                                    color: colorScheme.primary, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${_target!.displayName} · ${_target!.walletBalance ?? 0} EGP',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _target = null),
                                  child: Icon(Icons.close,
                                      size: 16, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                ),
                              ]),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(
                              child: ToggleChip(
                                label:
                                    '➕ ${t(language: lang, ar: 'إضافة', en: 'Add')}',
                                selected: _add,
                                selectedColor: AppColors.green,
                                onTap: () =>
                                    setState(() => _add = true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ToggleChip(
                                label:
                                    '➖ ${t(language: lang, ar: 'خصم', en: 'Deduct')}',
                                selected: !_add,
                                selectedColor: AppColors.red,
                                onTap: () =>
                                    setState(() => _add = false),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          CustomTextField(
                            controller: _amountCtrl,
                            label: t(language: lang,
                                ar: 'المبلغ (جنيه)', en: 'Amount (EGP)'),
                            keyboardType: TextInputType.number,
                            prefixIcon:
                                const Icon(Icons.attach_money, size: 18),
                          ),
                          const SizedBox(height: 8),
                          CustomTextField(
                            controller: _noteCtrl,
                            label: t(language: lang,
                                ar: 'ملاحظة (اختياري)', en: 'Note (optional)'),
                          ),
                          const SizedBox(height: 14),
                          CustomButton(
                            text: t(language: lang,
                                ar: '💾 تطبيق العملية', en: '💾 Apply'),
                            onPressed: _target == null
                                ? null
                                : () async {
                                    final int? amount = int.tryParse(
                                        _amountCtrl.text.trim());
                                    if (amount == null || amount <= 0) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                        content: Text(t(
                                            language: lang,
                                            ar: 'أدخل مبلغاً صحيحاً.',
                                            en: 'Enter a valid amount.')),
                                      ));
                                      return;
                                    }
                                    try {
                                      final admin = ref
                                          .read(currentUserProfileProvider)
                                          .valueOrNull;
                                      if (admin == null) return;
                                      await ref
                                          .read(adminControllerProvider.notifier)
                                          .walletOperation(
                                            target: _target!,
                                            amount: amount,
                                            add: _add,
                                            admin: admin,
                                            note: _noteCtrl.text.trim(),
                                          );
                                      setState(() {
                                        _target = null;
                                        _amountCtrl.clear();
                                        _noteCtrl.clear();
                                      });
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                        content: Text(t(
                                            language: lang,
                                            ar: 'تمت العملية بنجاح.',
                                            en: 'Operation completed.')),
                                      ));
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                              content:
                                                  Text(e.toString())));
                                    }
                                  },
                          ),
                        ]),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    t(language: lang,
                        ar: 'أرصدة المستخدمين', en: 'User Balances'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                ]);
              }
              final AppUser u = filtered[i - 1];
              return GestureDetector(
                onTap: () => setState(() => _target = u),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: _target?.uid == u.uid
                        ? colorScheme.primary.withValues(alpha: 0.1)
                        : colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _target?.uid == u.uid
                          ? colorScheme.primary.withValues(alpha: 0.4)
                          : colorScheme.onSurface.withValues(alpha: 0.1),
                      width: _target?.uid == u.uid ? 1.5 : 1,
                    ),
                  ),
                  child: Row(children: [
                    Text(
                      '${u.walletBalance ?? 0} EGP',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: (u.walletBalance ?? 0) >= 0
                            ? AppColors.green : AppColors.red,
                      ),
                    ),
                    const Spacer(),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(u.displayName,
                              style: theme.textTheme.titleSmall),
                          Text(u.nid ?? '',
                              style: theme.textTheme.labelSmall),
                        ]),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          colorScheme.primary.withValues(alpha: 0.12),
                      child: Text(
                        (u.fname?.isNotEmpty == true
                                ? u.fname![0] : 'U')
                            .toUpperCase(),
                        style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 14),
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
    ]);
  }
}
