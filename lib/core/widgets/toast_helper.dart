import 'package:flutter/material.dart';
import '../theme/app_colors.dart';


enum ToastType { success, error, info, warning }

class ToastHelper {
  static void show(
    BuildContext context, {
    required ToastType type,
    required String title,
    required String message,
  }) {
    final scaffold = ScaffoldMessenger.of(context);
    
    Color barColor;
    IconData iconData;
    switch (type) {
      case ToastType.success:
        barColor = AppColors.green;
        iconData = Icons.check_circle_outline;
        break;
      case ToastType.error:
        barColor = AppColors.red;
        iconData = Icons.error_outline;
        break;
      case ToastType.info:
        barColor = AppColors.darkText2;
        iconData = Icons.info_outline;
        break;
      case ToastType.warning:
        barColor = AppColors.yellow;
        iconData = Icons.warning_amber_rounded;
        break;
    }

    scaffold.showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Container(
          decoration: BoxDecoration(
            color: const Color(0xD80A0A0E), // rgba(10,10,14,0.85)
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 24,
                offset: Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // The colored bottom bar
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 3,
                  color: barColor,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(iconData, color: barColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            style: TextStyle(
                              color: barColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            message,
                            style: const TextStyle(
                              color: AppColors.darkText2,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 10, left: 20, right: 20),
        duration: const Duration(milliseconds: 3500),
      ),
    );
  }
}
