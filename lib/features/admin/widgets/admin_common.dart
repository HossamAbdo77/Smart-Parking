import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';

DateTime? _toDateTime(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String fmtDate(DateTime v) =>
    DateFormat('yyyy-MM-dd – HH:mm').format(v.toLocal());

Color statusColor(String status) {
  switch (status) {
    case 'active': return AppColors.green;
    case 'pending': return AppColors.yellow;
    case 'suspended': return AppColors.red;
    default: return AppColors.darkText2;
  }
}

Color resStatusColor(String status) {
  switch (status) {
    case 'active': return AppColors.green;
    case 'pending': return AppColors.yellow;
    case 'cancelled':
    case 'suspended': return AppColors.red;
    default: return AppColors.darkText2;
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });
  final String emoji;
  final String label;
  final String value;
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          Text(label,
              style: theme.textTheme.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ]),
        const Spacer(),
        Text(value,
            style: theme.textTheme.headlineMedium?.copyWith(
                color: color, fontWeight: FontWeight.w900),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class QuickAction extends StatelessWidget {
  const QuickAction({
    super.key,
    required this.emoji,
    required this.label,
    required this.onTap,
  });
  final String emoji;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.18)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(label,
              style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

class TypeChip extends StatelessWidget {
  const TypeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color
                : theme.colorScheme.onSurface.withValues(alpha: 0.2),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Center(
          child: Text(label,
              style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? color : null)),
        ),
      ),
    );
  }
}

class ToggleChip extends StatelessWidget {
  const ToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? selectedColor.withValues(alpha: 0.12)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? selectedColor
                : theme.colorScheme.onSurface.withValues(alpha: 0.2),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Center(
          child: Text(label,
              style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? selectedColor : null)),
        ),
      ),
    );
  }
}

class StatusOption extends StatelessWidget {
  const StatusOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.1)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color
                : theme.colorScheme.onSurface.withValues(alpha: 0.15),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Text(label,
            style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight:
                    selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? color : null)),
      ),
    );
  }
}

class WalletLogEntry {
  WalletLogEntry({
    required this.id,
    required this.uid,
    required this.name,
    required this.type,
    required this.amount,
    required this.oldBalance,
    required this.newBalance,
    required this.time,
    this.suspicious = false,
    this.note,
  });

  final String id;
  final String uid;
  final String name;
  final String type;
  final int amount;
  final int oldBalance;
  final int newBalance;
  final DateTime time;
  final bool suspicious;
  final String? note;

  factory WalletLogEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return WalletLogEntry(
      id: doc.id,
      uid: (data['uid'] as String?) ?? '',
      name: (data['name'] as String?) ?? '-',
      type: (data['type'] as String?) ?? 'unknown',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      oldBalance: (data['oldBal'] as num?)?.toInt() ?? 0,
      newBalance: (data['newBal'] as num?)?.toInt() ?? 0,
      time: _toDateTime(data['time']) ?? DateTime.now(),
      suspicious: data['suspicious'] as bool? ?? false,
      note: data['note'] as String?,
    );
  }
}

class WalletLogCard extends StatelessWidget {
  const WalletLogCard({super.key, required this.log});
  final WalletLogEntry log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color color = log.suspicious ? AppColors.red : theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            '${log.oldBalance} → ${log.newBalance} EGP',
            style: theme.textTheme.bodySmall,
          ),
          Text(fmtDate(log.time),
              style: theme.textTheme.labelSmall),
          if ((log.note ?? '').isNotEmpty)
            Text(log.note!,
                style: theme.textTheme.bodySmall),
        ]),
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            if (log.suspicious)
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.red, size: 14),
            const SizedBox(width: 4),
            AppBadge(label: log.type, color: color),
          ]),
          const SizedBox(height: 4),
          Text(log.name,
              style: theme.textTheme.titleSmall),
          Text(
            '${log.amount >= 0 ? '+' : ''}${log.amount} EGP',
            style: theme.textTheme.titleMedium?.copyWith(
              color: log.amount >= 0 ? AppColors.green : AppColors.red,
              fontWeight: FontWeight.w900,
            ),
          ),
        ]),
        const SizedBox(width: 10),
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Icon(
              log.suspicious
                  ? Icons.warning_amber_rounded
                  : Icons.account_balance_wallet_outlined,
              color: color,
              size: 18,
            ),
          ),
        ),
      ]),
    );
  }
}

class ActivityLogEntry {
  ActivityLogEntry({
    required this.id,
    required this.action,
    required this.adminUid,
    required this.adminName,
    required this.targetUid,
    required this.targetName,
    required this.details,
    required this.time,
  });

  final String id;
  final String action;
  final String adminUid;
  final String adminName;
  final String targetUid;
  final String targetName;
  final String details;
  final DateTime time;

  factory ActivityLogEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return ActivityLogEntry(
      id: doc.id,
      action: (data['action'] as String?) ?? 'unknown',
      adminUid: (data['adminUid'] as String?) ?? '',
      adminName: (data['adminName'] as String?) ?? '-',
      targetUid: (data['targetUid'] as String?) ?? '',
      targetName: (data['targetName'] as String?) ?? '-',
      details: (data['details'] as String?) ?? '',
      time: _toDateTime(data['time']) ?? DateTime.now(),
    );
  }
}

class ActivityLogCard extends StatelessWidget {
  const ActivityLogCard({super.key, required this.entry});
  final ActivityLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color accentColor = theme.colorScheme.primary;

    IconData icon;
    Color iconColor;
    switch (entry.action) {
      case 'user_edit':
        icon = Icons.edit_outlined;
        iconColor = accentColor;
        break;
      case 'user_delete':
        icon = Icons.delete_outline;
        iconColor = AppColors.red;
        break;
      case 'user_suspend':
        icon = Icons.block;
        iconColor = AppColors.red;
        break;
      case 'user_activate':
        icon = Icons.check_circle_outline;
        iconColor = AppColors.green;
        break;
      case 'wallet_topup':
        icon = Icons.add_circle_outline;
        iconColor = AppColors.green;
        break;
      case 'wallet_deduct':
        icon = Icons.remove_circle_outline;
        iconColor = AppColors.red;
        break;
      case 'plan_upgrade':
        icon = Icons.star_outline;
        iconColor = AppColors.yellow;
        break;
      case 'plan_cancel':
        icon = Icons.star_half;
        iconColor = AppColors.orange;
        break;
      default:
        icon = Icons.info_outline;
        iconColor = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconColor.withValues(alpha: 0.15)),
      ),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.action.replaceAll('_', ' ').toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                    color: iconColor, fontWeight: FontWeight.w700)),
            Text('${entry.adminName} → ${entry.targetName}',
                style: theme.textTheme.bodySmall),
            if (entry.details.isNotEmpty)
              Text(entry.details,
                  style: theme.textTheme.labelSmall),
          ]),
        ),
        Text(fmtDate(entry.time),
            style: theme.textTheme.labelSmall),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.message});
  final String emoji;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.08)),
      ),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 40)),
        const SizedBox(height: 10),
        Text(message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium),
      ]),
    );
  }
}
