import 'package:flutter/material.dart';

class AppColorSwatches extends StatelessWidget {
  const AppColorSwatches({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Color? selected;
  final ValueChanged<Color> onSelected;

  static const List<Color> _colors = [
    Color(0xFF1A1A1A), // أسود
    Color(0xFFFFFFFF), // أبيض
    Color(0xFFCCCCCC), // فضي
    Color(0xFF6B6B6B), // رمادي
    Color(0xFFD4A030), // ذهبي
    Color(0xFFB76E2C), // برونزي
    Color(0xFFCC0000), // أحمر
    Color(0xFF0000CC), // أزرق
    Color(0xFF006600), // أخضر
    Color(0xFFCC6600), // برتقالي
    Color(0xFF6600CC), // بنفسجي
    Color(0xFFCC0066), // وردي
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _colors.map((color) {
        final isSelected = selected == color;
        return GestureDetector(
          onTap: () => onSelected(color),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: color == const Color(0xFFFFFFFF)
                    ? Colors.grey.withValues(alpha: 0.4)
                    : color.withValues(alpha: 0.8),
                width: 2,
              ),
              boxShadow: isSelected
                  ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 1)]
                  : null,
            ),
            child: isSelected
                ? const Center(child: Icon(Icons.check, size: 16, color: Colors.white))
                : null,
          ),
        );
      }).toList(),
    );
  }
}
