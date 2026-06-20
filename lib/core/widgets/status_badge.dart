import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Coloured pill badge for reservation/booking status.
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  static String _label(String s) {
    switch (s) {
      case 'active':
        return 'Active';
      case 'done':
        return 'Done';
      case 'cancelled':
        return 'Cancelled';
      case 'pending_payment':
        return 'Pending Payment';
      case 'suspended':
        return 'Suspended';
      case 'waiting':
        return 'Waiting';
      default:
        return s;
    }
  }

  static Color _color(String s) {
    switch (s) {
      case 'active':
        return AppColors.green;
      case 'done':
        return AppColors.darkText2;
      case 'cancelled':
        return AppColors.red;
      case 'pending_payment':
        return AppColors.yellow;
      case 'suspended':
        return AppColors.orange;
      case 'waiting':
        return AppColors.darkAccent;
      default:
        return AppColors.darkText2;
    }
  }

  static String _emoji(String s) {
    switch (s) {
      case 'active':
        return '🟢';
      case 'done':
        return '✅';
      case 'cancelled':
        return '🔴';
      case 'pending_payment':
        return '🟡';
      case 'suspended':
        return '🔶';
      case 'waiting':
        return '⏳';
      default:
        return '●';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_emoji(status), style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 4),
          Text(
            _label(status),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
