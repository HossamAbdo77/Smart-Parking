import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppParkingSlot extends StatelessWidget {
  const AppParkingSlot({
    super.key,
    required this.slotId,
    required this.occupied,
    required this.isMine,
    required this.isQueued,
    this.isFaculty = false,
    this.showTimer = false,
    this.timerText,
    this.onTap,
    this.size = 64,
  });

  final String slotId;
  final bool occupied;
  final bool isMine;
  final bool isQueued;
  final bool isFaculty;
  final bool showTimer;
  final String? timerText;
  final VoidCallback? onTap;
  final double size;

  Color get _borderColor {
    if (isMine) return AppColors.yellow;
    if (isQueued) return AppColors.orange;
    if (isFaculty) return AppColors.green;
    if (occupied) return AppColors.red;
    return AppColors.green;
  }

  Color get _fillColor {
    if (isMine) return AppColors.yellow.withValues(alpha: 0.15);
    if (isQueued) return AppColors.orange.withValues(alpha: 0.15);
    if (isFaculty) return AppColors.green.withValues(alpha: 0.12);
    if (occupied) return AppColors.red.withValues(alpha: 0.12);
    return AppColors.green.withValues(alpha: 0.12);
  }

  IconData get _icon {
    if (isMine) return Icons.directions_car_filled;
    if (isQueued) return Icons.hourglass_bottom;
    if (occupied) return Icons.no_crash;
    return Icons.local_parking;
  }

  String get _badge {
    if (isMine) return '🚘';
    if (isQueued) return 'Q';
    if (occupied) return '🚗';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor, width: isMine ? 2 : 1.8),
          color: _fillColor,
          boxShadow: isMine
              ? [BoxShadow(color: AppColors.yellow.withValues(alpha: 0.2), blurRadius: 8)]
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: showTimer && timerText != null
                  ? Text(timerText!, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _borderColor))
                  : Icon(_icon, size: size * 0.34, color: _borderColor),
            ),
            if (_badge.isNotEmpty)
              Positioned(right: 4, top: 3, child: Text(_badge, style: const TextStyle(fontSize: 10))),
            Positioned(
              left: 4, bottom: 3,
              child: Text(
                slotId.contains('_') ? slotId.split('_').last : slotId,
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: _borderColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
