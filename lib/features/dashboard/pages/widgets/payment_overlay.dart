import 'dart:async';
import 'package:flutter/material.dart';

class PaymentOverlay {
  static const Map<String, Map<String, String>> _methodLabels = <String, Map<String, String>>{
    'vf_cash': <String, String>{
      'name': 'Vodafone Cash',
      'icon': '📲',
      'hint_ar': 'اتصل بـ *9*1# واختر تأكيد الطلب',
      'hint_en': 'Dial *9*1# and confirm the request',
    },
    'or_cash': <String, String>{
      'name': 'Orange Cash',
      'icon': '🟠',
      'hint_ar': 'افتح تطبيق Orange Cash وأكد الطلب',
      'hint_en': 'Open Orange Cash app and confirm',
    },
    'et_cash': <String, String>{
      'name': 'Etisalat Cash',
      'icon': '🔵',
      'hint_ar': 'افتح تطبيق e& Money وأكد الطلب',
      'hint_en': 'Open e& Money app and confirm',
    },
  };

  static Future<bool> show({
    required BuildContext context,
    required String method,
    required Future<bool> Function() onWait,
    int totalSecs = 60,
  }) async {
    final lang = Localizations.localeOf(context).languageCode;
    final isAr = lang == 'ar';
    final m = _methodLabels[method] ?? _methodLabels['vf_cash']!;

    final overlay = OverlayEntry(
      builder: (ctx) {
        return _PaymentOverlayWidget(
          methodName: m['name']!,
          icon: m['icon']!,
          hint: isAr ? m['hint_ar']! : m['hint_en']!,
          totalSecs: totalSecs,
          isAr: isAr,
        );
      },
    );

    Overlay.of(context).insert(overlay);

    try {
      final confirmed = await onWait();
      overlay.remove();

      if (context.mounted) {
        final resultOverlay = OverlayEntry(
          builder: (_) => _PaymentResultOverlay(success: confirmed, isAr: isAr),
        );
        Overlay.of(context).insert(resultOverlay);
        await Future.delayed(Duration(milliseconds: confirmed ? 1200 : 2000));
        resultOverlay.remove();
      }

      return confirmed;
    } catch (_) {
      overlay.remove();
      return false;
    }
  }
}

class _PaymentOverlayWidget extends StatefulWidget {
  final String methodName;
  final String icon;
  final String hint;
  final int totalSecs;
  final bool isAr;

  const _PaymentOverlayWidget({
    required this.methodName,
    required this.icon,
    required this.hint,
    required this.totalSecs,
    required this.isAr,
  });

  @override
  State<_PaymentOverlayWidget> createState() => _PaymentOverlayWidgetState();
}

class _PaymentOverlayWidgetState extends State<_PaymentOverlayWidget>
    with SingleTickerProviderStateMixin {
  late int _remaining;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.totalSecs;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining > 0) {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _remaining / widget.totalSecs;
    final isExpired = _remaining <= 0;

    return Material(
      color: Colors.black.withValues(alpha: 0.82),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isExpired
                  ? Colors.red.withValues(alpha: 0.5)
                  : const Color(0xFF34D399).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(120, 120),
                      painter: _ArcPainter(
                        progress: progress,
                        color: isExpired ? Colors.red : const Color(0xFF34D399),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_remaining',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF34D399),
                            height: 1,
                          ),
                        ),
                        Text(
                          widget.isAr ? 'ثانية' : 'sec',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                widget.icon,
                style: const TextStyle(fontSize: 32),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isAr ? 'في انتظار تأكيد الدفع' : 'Awaiting Payment Confirmation',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.hint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.65),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFF34D399),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              Text(
                widget.isAr
                    ? 'سيتم إلغاء الطلب تلقائياً إذا لم يتم التأكيد'
                    : 'Request will cancel automatically if not confirmed',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    canvas.drawCircle(rect.center, rect.width / 2, paint);

    paint.color = color;
    paint.strokeWidth = 8;
    canvas.drawArc(
      rect,
      -1.5708,
      6.28319 * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

class _PaymentResultOverlay extends StatefulWidget {
  final bool success;
  final bool isAr;

  const _PaymentResultOverlay({required this.success, required this.isAr});

  @override
  State<_PaymentResultOverlay> createState() => _PaymentResultOverlayState();
}

class _PaymentResultOverlayState extends State<_PaymentResultOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.82),
      child: Center(
        child: ScaleTransition(
          scale: _scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.success ? '✅' : '❌',
                style: const TextStyle(fontSize: 64),
              ),
              const SizedBox(height: 16),
              Text(
                widget.success
                    ? (widget.isAr ? 'تم الدفع بنجاح!' : 'Payment Confirmed!')
                    : (widget.isAr ? 'انتهت مهلة التأكيد' : 'Confirmation Timed Out'),
                style: TextStyle(
                  fontSize: widget.success ? 18 : 16,
                  fontWeight: FontWeight.w700,
                  color: widget.success
                      ? const Color(0xFF34D399)
                      : const Color(0xFFEF4444),
                ),
              ),
              if (!widget.success)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    widget.isAr
                        ? 'لم يتم الدفع. يمكنك المحاولة مرة أخرى.'
                        : 'Payment was not confirmed. Try again.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
