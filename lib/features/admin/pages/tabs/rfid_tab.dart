import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_language.dart';
import '../../../../core/utils/app_text.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../models/app_user.dart';
import '../../../../services/firebase_providers.dart';
import '../../widgets/admin_common.dart';

class RfidTab extends ConsumerStatefulWidget {
  const RfidTab({super.key});

  @override
  ConsumerState<RfidTab> createState() => _RfidTabState();
}

class _RfidTabState extends ConsumerState<RfidTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<AppUser> _allUsers = [];
  List<AppUser> _filtered = [];
  int _linked = 0;
  int _unlinked = 0;
  int _unpaidSessions = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _q => _searchCtrl.text.trim().toLowerCase();

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final adminService = ref.read(adminServiceProvider);
      final users = await adminService.fetchAllUsersForRfid();
      final unpaid = await adminService.countUnpaidSessions();
      int linked = 0, unlinked = 0;
      for (final u in users) {
        if ((u.rfidCardUID ?? '').isNotEmpty) {
          linked++;
        } else {
          unlinked++;
        }
      }
      if (!mounted) return;
      setState(() {
        _allUsers = users;
        _linked = linked;
        _unlinked = unlinked;
        _unpaidSessions = unpaid;
        _filter();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _filter() {
    final q = _q;
    if (q.isEmpty) {
      _filtered = List.from(_allUsers);
    } else {
      _filtered = _allUsers.where((u) {
        return u.displayName.toLowerCase().contains(q) ||
            (u.nid ?? '').contains(q) ||
            (u.rfidCardUID ?? '').toLowerCase().contains(q);
      }).toList();
    }
  }

  void _onSearch(String _) {
    setState(() => _filter());
  }

  Future<void> _unlinkCard(AppUser user) async {
    final lang = ref.watch(languageProvider);
    final L = lang == AppLanguage.ar;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Icon(Icons.link_off, color: Colors.red),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              L ? 'إلغاء ربط الكارت' : 'Unlink Card',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ]),
        content: Text(
          L
              ? 'هل تريد إلغاء ربط الكارت من حساب "${user.displayName}"؟'
              : 'Unlink card from "${user.displayName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(t(language: lang, ar: 'إلغاء الربط', en: 'Unlink')),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ref.read(adminServiceProvider).unlinkRfidCard(user.uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L ? '✅ تم إلغاء ربط الكارت.' : '✅ Card unlinked.'),
          backgroundColor: Colors.green.shade700,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  Future<void> _manualLinkCard(AppUser user) async {
    final lang = ref.watch(languageProvider);
    final L = lang == AppLanguage.ar;
    final currentUID = user.rfidCardUID ?? '';
    final ctrl = TextEditingController(text: currentUID);

    final newUID = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Icon(Icons.credit_card, color: Colors.green),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              L ? 'تعديل كارت RFID' : 'Edit RFID Card',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            L
                ? '${user.displayName}\nأدخل UID الكارت الجديد:'
                : '${user.displayName}\nEnter new Card UID:',
          ),
          const SizedBox(height: 12),
          CustomTextField(
            controller: ctrl,
            label: 'Card UID',
            prefixIcon: const Icon(Icons.credit_card, size: 18),
            hint: currentUID.isEmpty
                ? (L ? 'أدخل UID الكارت' : 'Enter Card UID')
                : currentUID,
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t(language: lang, ar: 'إلغاء', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(t(language: lang, ar: 'حفظ', en: 'Save')),
          ),
        ],
      ),
    );

    if (newUID == null || newUID.isEmpty) return;

    try {
      final ok = await ref
          .read(adminServiceProvider)
          .manualLinkRfidCard(user.uid, newUID);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L
                  ? '⚠️ هذا الكارت مرتبط بحساب آخر بالفعل!'
                  : '⚠️ This card is already linked to another account!',
            ),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L
              ? '✅ تم ربط الكارت: $newUID'
              : '✅ Card linked: $newUID'),
          backgroundColor: Colors.green.shade700,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // ── Header ──────────────────────────────────────
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${t(language: lang, ar: 'كروت RFID', en: 'RFID Cards')} 💳',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      t(
                        language: lang,
                        ar: 'ربط وإدارة كروت RFID المرتبطة بحسابات المستخدمين',
                        en: 'Manage RFID cards linked to user accounts',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ]),
            ),
            FilledButton.icon(
              onPressed: _loading ? null : _loadData,
              icon: _loading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: Text(
                  t(language: lang, ar: 'تحديث', en: 'Refresh')),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ]),
          const SizedBox(height: 16),

          // ── Search ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
            ),
            child: Column(children: [
              Row(children: [
                Text('🔍',
                    style: TextStyle(
                        fontSize: 16, color: cs.onSurface)),
                const SizedBox(width: 6),
                Text(
                  t(language: lang,
                      ar: 'ابحث عن مستخدم وكارته',
                      en: 'Search user & card'),
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800),
                ),
              ]),
              const SizedBox(height: 10),
              CustomTextField(
                controller: _searchCtrl,
                label: t(language: lang,
                    ar: 'الاسم أو الرقم القومي...',
                    en: 'Name or National ID...'),
                prefixIcon: const Icon(Icons.search, size: 18),
                onChanged: _onSearch,
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Stats Row ──────────────────────────────────
          Row(children: [
            Expanded(
              child: _StatBox(
                value: '$_linked',
                label: t(language: lang,
                    ar: 'كروت مرتبطة', en: 'Linked Cards'),
                color: cs.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatBox(
                value: '$_unlinked',
                label: t(language: lang,
                    ar: 'بدون كارت', en: 'No Card'),
                color: Colors.amber.shade500,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatBox(
                value: '$_unpaidSessions',
                label: t(language: lang,
                    ar: 'جلسات غير مدفوعة', en: 'Unpaid Sessions'),
                color: Colors.red.shade400,
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // ── Cards List ────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
            ),
            child: Column(children: [
              Row(children: [
                Text('📋',
                    style: TextStyle(
                        fontSize: 16, color: cs.onSurface)),
                const SizedBox(width: 6),
                Text(
                  t(language: lang,
                      ar: 'كل الكروت المرتبطة',
                      en: 'All Linked Cards'),
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800),
                ),
              ]),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_filtered.isEmpty)
                EmptyState(
                  emoji: '💳',
                  message: t(language: lang,
                      ar: 'لا يوجد كروت مرتبطة.',
                      en: 'No cards linked yet.'),
                )
              else
                ..._filtered.map((u) => _RfidUserCard(
                      user: u,
                      lang: lang,
                      onEdit: () => _manualLinkCard(u),
                      onUnlink: () => _unlinkCard(u),
                    )),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.value,
    required this.label,
    required this.color,
  });
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Text(value,
            style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(label,
            style: theme.textTheme.labelSmall,
            textAlign: TextAlign.center),
      ]),
    );
  }
}

class _RfidUserCard extends StatelessWidget {
  const _RfidUserCard({
    required this.user,
    required this.lang,
    this.onEdit,
    this.onUnlink,
  });
  final AppUser user;
  final AppLanguage lang;
  final VoidCallback? onEdit;
  final VoidCallback? onUnlink;

  String _catLabel() {
    switch (user.category) {
      case 'student':
        return '🎓 ${t(language: lang, ar: 'طالب', en: 'Student')}';
      case 'employee':
        return '💼 ${t(language: lang, ar: 'موظف', en: 'Employee')}';
      case 'faculty':
        return '👨‍🏫 ${t(language: lang, ar: 'دكتور', en: 'Faculty')}';
      case 'admin':
        return '⚙️ ${t(language: lang, ar: 'أدمن', en: 'Admin')}';
      case 'owner':
        return '👑 ${t(language: lang, ar: 'أونر', en: 'Owner')}';
      case 'visitor':
        return '👤 ${t(language: lang, ar: 'زائر', en: 'Visitor')}';
      default:
        return user.category ?? '-';
    }
  }

  Color _catColor() {
    switch (user.category) {
      case 'student':
        return Colors.green.shade400;
      case 'faculty':
        return Colors.amber.shade500;
      case 'admin':
        return Colors.orange.shade400;
      case 'owner':
        return Colors.red.shade400;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasCard = (user.rfidCardUID ?? '').isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasCard
              ? cs.primary.withValues(alpha: 0.15)
              : cs.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: Column(children: [
        // Row 1: Info
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: cs.primary.withValues(alpha: 0.12),
            backgroundImage: user.photoURL != null
                ? NetworkImage(user.photoURL!)
                : null,
            child: user.photoURL == null
                ? Text(
                    (user.fname?.isNotEmpty == true
                            ? user.fname![0]
                            : 'U')
                        .toUpperCase(),
                    style: TextStyle(
                        color: cs.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 14),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName,
                      style: theme.textTheme.titleSmall),
                  if ((user.nid ?? '').isNotEmpty)
                    Text(user.nid!,
                        style: theme.textTheme.labelSmall),
                ]),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppBadge(label: _catLabel(), color: _catColor()),
              const SizedBox(height: 4),
              Text(
                '${user.walletBalance ?? 0} EGP',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: cs.primary,
                ),
              ),
            ],
          ),
        ]),
        const SizedBox(height: 8),
        // Row 2: Card UID
        Row(children: [
          if (hasCard)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: cs.primary.withValues(alpha: 0.15)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.credit_card,
                    size: 13, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  user.rfidCardUID!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 1.5,
                    color: cs.primary,
                  ),
                ),
              ]),
            )
          else
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline,
                  size: 14, color: Colors.red),
              const SizedBox(width: 4),
              Text(
                t(language: lang,
                    ar: 'لا يوجد كارت',
                    en: 'No card'),
                style: TextStyle(
                    color: Colors.red.shade400, fontSize: 12),
              ),
            ]),
        ]),
        const SizedBox(height: 8),
        // Row 3: Actions
        Row(children: [
          _ActionBtn(
            icon: hasCard
                ? Icons.edit_outlined
                : Icons.add_link_outlined,
            label: hasCard
                ? t(language: lang, ar: 'تعديل', en: 'Edit')
                : t(language: lang,
                    ar: 'ربط كارت', en: 'Link Card'),
            color: Colors.green.shade400,
            onPressed: onEdit,
          ),
          const SizedBox(width: 6),
          if (hasCard)
            _ActionBtn(
              icon: Icons.link_off,
              label: t(language: lang,
                  ar: 'إلغاء', en: 'Unlink'),
              color: Colors.red.shade400,
              isOutlined: true,
              onPressed: onUnlink,
            ),
        ]),
      ]),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    this.isOutlined = false,
    this.onPressed,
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
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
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
        textStyle:
            const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}
