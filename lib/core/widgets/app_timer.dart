import 'dart:async';

import 'package:flutter/material.dart';

class AppTimer extends StatefulWidget {
  const AppTimer({
    super.key,
    required this.endTime,
    this.onExpired,
    this.style,
    this.expiredText = 'Expired',
  });

  final DateTime endTime;
  final VoidCallback? onExpired;
  final TextStyle? style;
  final String expiredText;

  @override
  State<AppTimer> createState() => _AppTimerState();
}

class _AppTimerState extends State<AppTimer> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
  }

  void _updateRemaining() {
    final diff = widget.endTime.difference(DateTime.now());
    if (diff.isNegative) {
      _timer?.cancel();
      widget.onExpired?.call();
      if (mounted) setState(() => _remaining = Duration.zero);
      return;
    }
    if (mounted) setState(() => _remaining = diff);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative || _remaining == Duration.zero) {
      return Text(widget.expiredText, style: widget.style);
    }

    final h = _remaining.inHours;
    final m = _remaining.inMinutes.remainder(60);
    final s = _remaining.inSeconds.remainder(60);

    String text;
    if (h > 0) {
      text = '${h}h ${m.toString().padLeft(2, '0')}m';
    } else {
      text = '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }

    return Text(text, style: widget.style);
  }
}
