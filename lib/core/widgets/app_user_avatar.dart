import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class AppUserAvatar extends StatelessWidget {
  const AppUserAvatar({
    super.key,
    this.photoURL,
    this.name = '',
    this.radius = 28,
    this.onTap,
    this.onUpload,
  });

  final String? photoURL;
  final String name;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onUpload;

  String get _initials {
    if (name.isEmpty) return 'U';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final widget = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
      backgroundImage: photoURL != null ? CachedNetworkImageProvider(photoURL!) : null,
      child: photoURL == null
          ? Text(
              _initials,
              style: TextStyle(
                fontSize: radius * 0.75,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.primary,
              ),
            )
          : null,
    );

    if (onTap != null || onUpload != null) {
      return GestureDetector(
        onTap: onTap ?? onUpload,
        child: Stack(
          children: [
            widget,
            if (onUpload != null)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: radius * 0.6,
                  height: radius * 0.6,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.scaffoldBackgroundColor, width: 2),
                  ),
                  child: Icon(Icons.camera_alt, size: radius * 0.3, color: Colors.black),
                ),
              ),
          ],
        ),
      );
    }

    return widget;
  }
}
