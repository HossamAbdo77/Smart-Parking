import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/app_user.dart';
import '../../../../services/app_data_providers.dart';
import '../../../../services/firebase_providers.dart';
import '../../widgets/admin_common.dart';
import '../admin_providers.dart';
import '../modals/delete_user_modal.dart';
import '../modals/edit_user_modal.dart';
import '../modals/subscription_modal.dart';
import '../modals/suspend_activate_modal.dart';

const int _kPageSize = 20;

class UsersTab extends ConsumerStatefulWidget {
  const UsersTab({super.key});

  @override
  ConsumerState<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<UsersTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filterCategory = 'all';
  int _currentPage = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final usersAsync = ref.watch(adminUsersProvider);
    final me = ref.watch(currentUserProfileProvider).valueOrNull;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final allUsers = usersAsync.valueOrNull ?? [];
    final String q = _searchCtrl.text.trim().toLowerCase();
    List<AppUser> filtered = allUsers.where((u) {
      if (_filterCategory != 'all' && u.category != _filterCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return u.displayName.toLowerCase().contains(q) ||
          (u.email ?? '').toLowerCase().contains(q) ||
          (u.nid ?? '').contains(q);
    }).toList();

    filtered.sort((a, b) {
      final aTime = a.createdAt ?? DateTime(2000);
      final bTime = b.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });

    final int totalPages =
        (filtered.length / _kPageSize).ceil().clamp(1, 999);
    final int page = _currentPage.clamp(0, totalPages - 1);
    final int start = page * _kPageSize;
    final int end = (start + _kPageSize).clamp(0, filtered.length);
    final List<AppUser> pageUsers = filtered.sublist(start, end);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(children: [
          CustomTextField(
            controller: _searchCtrl,
            label: t(language: lang,
                ar: 'بحث (اسم / إيميل / رقم قومي)',
                en: 'Search (name / email / NID)'),
            prefixIcon: const Icon(Icons.search, size: 18),
            onChanged: (_) => setState(() => _currentPage = 0),
          ),
          const SizedBox(height: 10),
          Row(children: [
            _FilterChip(
              label: t(language: lang, ar: 'الكل', en: 'All'),
              selected: _filterCategory == 'all',
              count: allUsers.length,
              onTap: () => setState(() {
                _filterCategory = 'all';
                _currentPage = 0;
              }),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: '🎓 ${t(language: lang, ar: 'طلاب', en: 'Students')}',
              selected: _filterCategory == 'student',
              count: allUsers.where((u) => u.category == 'student').length,
              onTap: () => setState(() {
                _filterCategory = 'student';
                _currentPage = 0;
              }),
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: '👨‍🏫 ${t(language: lang, ar: 'دكاترة', en: 'Faculty')}',
              selected: _filterCategory == 'faculty',
              count: allUsers.where((u) => u.category == 'faculty').length,
              onTap: () => setState(() {
                _filterCategory = 'faculty';
                _currentPage = 0;
              }),
            ),
          ]),
          if (totalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${start + 1}-$end ${t(language: lang, ar: 'من', en: 'of')} ${filtered.length}',
                  style: theme.textTheme.labelSmall,
                ),
                Row(children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 20),
                    onPressed: page > 0
                        ? () => setState(() => _currentPage--)
                        : null,
                    style: IconButton.styleFrom(
                        foregroundColor: colorScheme.primary),
                  ),
                  Text('${page + 1} / $totalPages',
                      style: theme.textTheme.bodySmall),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 20),
                    onPressed: page < totalPages - 1
                        ? () => setState(() => _currentPage++)
                        : null,
                    style: IconButton.styleFrom(
                        foregroundColor: colorScheme.primary),
                  ),
                ]),
              ],
            ),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: usersAsync.isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(adminUsersProvider);
                },
                child: pageUsers.isEmpty
                    ? ListView(children: [
                        EmptyState(
                          emoji: '👥',
                          message: t(language: lang,
                              ar: 'لا يوجد مستخدمين.',
                              en: 'No users found.'),
                        ),
                      ])
                    : ListView.builder(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: pageUsers.length,
                        itemBuilder: (_, int i) {
                          final AppUser u = pageUsers[i];
                          final bool isSelf = u.uid == me?.uid;
                          final bool targetIsOwner = u.category == 'owner';
                          final bool canDelete =
                              !isSelf && !targetIsOwner;
                          final bool canToggle =
                              !isSelf && !targetIsOwner;
                          final bool canEdit = !targetIsOwner ||
                              me?.category == 'owner';

                          return _UserTableCard(
                            user: u,
                            lang: lang,
                            isSelf: isSelf,
                            canDelete: canDelete,
                            canToggle: canToggle,
                            onEdit: canEdit
                                ? () => showEditUserModal(
                                    context, ref, u, lang, me,
                                    () => ref.invalidate(adminUsersProvider))
                                : null,
                            onToggle: canToggle
                                ? () async {
                                    final ok = await showSuspendActivateModal(
                                        context, ref, u, lang);
                                    if (ok == true && mounted) {
                                      ref.invalidate(adminUsersProvider);
                                    }
                                  }
                                : null,
                            onDelete: canDelete
                                ? () async {
                                    final ok = await showDeleteUserModal(
                                        context, ref, u, lang);
                                    if (ok == true && mounted) {
                                      ref.invalidate(adminUsersProvider);
                                    }
                                  }
                                : null,
                            onForceLogout: !isSelf && !targetIsOwner
                                ? () async {
                                    final ok = await _confirmForceLogout(
                                        context, ref, u, lang);
                                    if (ok && mounted) {
                                      ref.invalidate(adminUsersProvider);
                                    }
                                  }
                                : null,
                            onManageSubscription: () async {
                              final changed = await showSubscriptionModal(context, ref, u, lang);
                              if (changed && mounted) {
                                ref.invalidate(adminUsersProvider);
                              }
                            },
                          );
                        },
                      ),
              ),
      ),
    ]);
  }

  Future<bool> _confirmForceLogout(
      BuildContext context, WidgetRef ref, AppUser user, AppLanguage lang) async {
    final theme = Theme.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Row(children: [
              const Icon(Icons.logout, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                  t(language: lang, ar: 'تسجيل خروج', en: 'Force Logout'),
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.orange)),
            ]),
            content: Text(
              t(language: lang,
                  ar: 'سيتم تسجيل خروج ${user.displayName} فوراً.',
                  en: '${user.displayName} will be signed out immediately.'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await ref.read(forceLogoutServiceProvider).setForceLogout(
                      uid: user.uid,
                      reason: t(language: lang,
                          ar: 'تم تسجيل خروجك من الإدارة.',
                          en: 'You were signed out by admin.'),
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx, true);
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.toString())));
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(t(language: lang, ar: 'تأكيد', en: 'Confirm'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.count,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? color
                : theme.colorScheme.onSurface.withValues(alpha: 0.15),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? color : null)),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.2)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? color : null)),
          ),
        ]),
      ),
    );
  }
}

Color _semanticStatusColor(String status) {
  switch (status) {
    case 'active': return Colors.green.shade400;
    case 'pending': return Colors.amber.shade500;
    case 'suspended': return Colors.red.shade400;
    default: return Colors.grey;
  }
}

Color _semanticCategoryColor(String category) {
  switch (category) {
    case 'student': return Colors.green.shade400;
    case 'faculty': return Colors.amber.shade500;
    case 'admin': return Colors.orange.shade400;
    case 'owner': return Colors.red.shade400;
    default: return Colors.grey;
  }
}

String _categoryEmoji(String category) {
  switch (category) {
    case 'student': return '🎓';
    case 'faculty': return '👨‍🏫';
    case 'admin': return '⚙️';
    case 'owner': return '👑';
    default: return '❓';
  }
}

class _UserTableCard extends StatelessWidget {
  const _UserTableCard({
    required this.user,
    required this.lang,
    required this.isSelf,
    required this.canDelete,
    required this.canToggle,
    this.onEdit,
    this.onToggle,
    this.onDelete,
    this.onForceLogout,
    this.onManageSubscription,
  });

  final AppUser user;
  final AppLanguage lang;
  final bool isSelf;
  final bool canDelete;
  final bool canToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onForceLogout;
  final VoidCallback? onManageSubscription;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final statusCol = _semanticStatusColor(user.status ?? '');
    final catCol = _semanticCategoryColor(user.category ?? '');
    final balCol = (user.walletBalance ?? 0) >= 0
        ? Colors.green.shade400
        : Colors.red.shade400;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusCol.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              backgroundImage: user.photoURL != null
                  ? NetworkImage(user.photoURL!)
                  : null,
              child: user.photoURL == null
                  ? Text(
                      (user.fname?.isNotEmpty == true
                              ? user.fname![0] : 'U')
                          .toUpperCase(),
                      style: TextStyle(
                          color: cs.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: 15),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.displayName.isEmpty ? '-' : user.displayName,
                        style: theme.textTheme.titleSmall),
                    if (user.email != null)
                      Text(user.email!,
                          style: theme.textTheme.bodySmall),
                  ]),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppBadge(
                  label: '${_categoryEmoji(user.category ?? '')} ${user.category ?? '-'}',
                  color: catCol,
                ),
                const SizedBox(height: 4),
                AppBadge(
                  label: user.status ?? '-',
                  color: statusCol,
                ),
              ],
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _InfoItem(
                icon: Icons.badge_outlined,
                label: user.nid ?? '-',
              ),
              _InfoItem(
                icon: Icons.phone_outlined,
                label: user.phone ?? '-',
              ),
              _InfoItem(
                icon: Icons.directions_car_outlined,
                label: user.vehicle ?? '-',
              ),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  user.plan == 'pro' ? Icons.star : Icons.inbox_outlined,
                  size: 13,
                  color: user.plan == 'pro'
                      ? Colors.amber.shade500
                      : cs.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  user.plan == 'pro'
                      ? 'Pro'
                      : t(language: lang, ar: 'أساسي', en: 'Basic'),
                  style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: user.plan == 'pro'
                          ? Colors.amber.shade500 : null),
                ),
              ]),
              Text(
                '${user.walletBalance ?? 0} EGP',
                style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900, color: balCol),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (onEdit != null)
              _ActionBtn(
                icon: Icons.edit_outlined,
                label: t(language: lang, ar: 'تعديل', en: 'Edit'),
                color: Colors.blue.shade400,
                onPressed: onEdit,
              ),
            if (onToggle != null)
              _ActionBtn(
                icon: user.status == 'suspended'
                    ? Icons.lock_open_outlined : Icons.block_outlined,
                label: user.status == 'suspended'
                    ? t(language: lang, ar: 'تفعيل', en: 'Activate')
                    : t(language: lang, ar: 'إيقاف', en: 'Suspend'),
                color: user.status == 'suspended'
                    ? Colors.green.shade400 : Colors.red.shade400,
                onPressed: onToggle,
              ),
            if (onDelete != null)
              _ActionBtn(
                icon: Icons.delete_outline,
                label: t(language: lang, ar: 'حذف', en: 'Delete'),
                color: Colors.red.shade400,
                isOutlined: true,
                onPressed: onDelete,
              ),
            if (onForceLogout != null)
              _ActionBtn(
                icon: Icons.logout,
                label: t(language: lang, ar: 'تسجيل خروج', en: 'Logout'),
                color: Colors.orange.shade400,
                isOutlined: true,
                onPressed: onForceLogout,
              ),
            if (onManageSubscription != null)
              _ActionBtn(
                icon: user.plan == 'pro' ? Icons.cancel_outlined : Icons.star_outline,
                label: user.plan == 'pro'
                    ? t(language: lang, ar: 'إلغاء الباقة', en: 'Cancel Plan')
                    : t(language: lang, ar: 'باقة', en: 'Plan'),
                color: user.plan == 'pro' ? Colors.red.shade400 : Colors.amber.shade500,
                isOutlined: true,
                onPressed: onManageSubscription,
              ),
          ]),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: cs.onSurface.withValues(alpha: 0.5)),
      const SizedBox(width: 4),
      Text(label, style: theme.textTheme.labelSmall),
    ]);
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    this.isOutlined = false,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final Color color;
  final bool isOutlined;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (isOutlined) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 14),
        label: Text(label, style: const TextStyle(fontSize: 11)),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        ),
      );
    }
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      style: FilledButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}
