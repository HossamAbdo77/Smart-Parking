import 'package:flutter/material.dart';

enum ModalStyle { dialog, bottomSheet }

Future<T?> showAppModal<T>({
  required BuildContext context,
  required Widget child,
  ModalStyle style = ModalStyle.bottomSheet,
  bool dismissible = true,
  double? height,
}) {
  if (style == ModalStyle.bottomSheet || MediaQuery.of(context).size.width < 600) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: height,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: child,
          ),
        ),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      content: SizedBox(
        width: 400,
        child: child,
      ),
    ),
  );
}
