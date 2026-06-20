import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class FloatingTabItem {
  final IconData? icon;
  final IconData? activeIcon;
  final String label;
  final String emoji;

  const FloatingTabItem({
    this.icon,
    this.activeIcon,
    this.label = '',
    this.emoji = '',
  });
}

class FloatingTabBar extends StatelessWidget {
  final int selectedIndex;
  final List<FloatingTabItem> items;
  final ValueChanged<int> onDestinationSelected;

  const FloatingTabBar({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final screenWidth = MediaQuery.of(context).size.width;
    final double itemWidth = max(50.0, (screenWidth - 52) / min(items.length, 6));
    final bool needsScroll = items.length * itemWidth + 20 > screenWidth - 32;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      margin: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom > 0 ? 8 : 12,
        left: 16,
        right: 16,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D12) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: isDark
            ? Border.all(color: const Color(0xFF1E293B), width: 1)
            : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: needsScroll
            ? const BouncingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(items.length, (i) {
            final isSelected = i == selectedIndex;
            return _TabBarItem(
              item: items[i],
              isSelected: isSelected,
              activeColor: activeColor,
              width: itemWidth,
              onTap: () => onDestinationSelected(i),
            );
          }),
        ),
      ),
    );
  }
}

class _TabBarItem extends StatelessWidget {
  final FloatingTabItem item;
  final bool isSelected;
  final Color activeColor;
  final double width;
  final VoidCallback onTap;

  const _TabBarItem({
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveColor = isDark ? AppColors.darkText2 : AppColors.lightText2;
    final activeBg =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: isSelected ? 44 : 34,
                height: isSelected ? 44 : 34,
                decoration: BoxDecoration(
                  color: isSelected ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: item.icon != null
                      ? Icon(
                          isSelected
                              ? (item.activeIcon ?? item.icon)
                              : item.icon,
                          size: 22,
                          color: isSelected ? activeColor : inactiveColor,
                        )
                      : Text(
                          item.emoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: isSelected ? 18 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: isDark && isSelected
                      ? [
                          BoxShadow(
                            color: activeColor.withValues(alpha: 0.5),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
