import 'dart:convert';
import 'package:http/http.dart' as http;

class Sha7nawyResult {
  final bool success;
  final String? refCode;
  final bool isRateLimit;
  final int? waitSecs;
  final String message;

  const Sha7nawyResult({
    required this.success,
    this.refCode,
    this.isRateLimit = false,
    this.waitSecs,
    this.message = '',
  });
}

class Sha7nawyService {
  Sha7nawyService();

  static const String _publicKey =
      'aFmtJM0t53pwHl8bV8rVAcKvNTTLhn11RxVfYp49M3tYuMYZPZMoG0czHmOiP0iEr8iJ4HFaqO6Z6bD3VSn4x2iseBQMe5guZEfb';
  static const String _base = 'https://gate.sha7nawy.com/api';

  Future<Sha7nawyResult> createPayment({
    required int amount,
    required String phone,
    required String method,
    String details = '',
    String client = '',
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/payment/create'),
        headers: <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': _publicKey,
        },
        body: jsonEncode(<String, dynamic>{
          'number': phone,
          'amount': amount,
          'method': method,
          'client': client,
          'details': details,
        }),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] == true &&
          data['data'] is Map<String, dynamic> &&
          (data['data'] as Map<String, dynamic>)['reference'] != null) {
        return Sha7nawyResult(
          success: true,
          refCode: (data['data'] as Map<String, dynamic>)['reference'] as String,
        );
      }

      final msg = (data['message'] as String?) ?? '';
      final isRateLimit = RegExp(
        r'دقيقت|دقيقة|minute|rate|limit|تكرار|cooldown',
        caseSensitive: false,
      ).hasMatch(msg);

      final secsMatch = RegExp(r'(\d+)\s*(ثانية|second|sec)', caseSensitive: false).firstMatch(msg);
      final minsMatch = RegExp(r'(\d+)\s*(دقيقة|دقيقت|minute|min)', caseSensitive: false).firstMatch(msg);
      int? waitSecs;
      if (secsMatch != null) {
        waitSecs = int.tryParse(secsMatch.group(1)!);
      } else if (minsMatch != null) {
        final mins = int.tryParse(minsMatch.group(1)!);
        if (mins != null) waitSecs = mins * 60;
      }

      return Sha7nawyResult(
        success: false,
        isRateLimit: isRateLimit,
        waitSecs: waitSecs,
        message: msg.isNotEmpty ? msg : 'فشل إنشاء طلب الدفع.',
      );
    } catch (_) {
      return const Sha7nawyResult(
        success: false,
        message: 'تعذّر الاتصال ببوابة الدفع.',
      );
    }
  }

  Future<bool> confirmPayment(String refCode) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/payment/confirm'),
        headers: <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': _publicKey,
        },
        body: jsonEncode(<String, dynamic>{'ref_code': refCode}),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data['status'] == true &&
          data['data'] is Map<String, dynamic> &&
          (data['data'] as Map<String, dynamic>)['status'] == 'completed';
    } catch (_) {
      return false;
    }
  }

  Future<bool> waitForConfirmation(
    String refCode, {
    int timeoutMs = 60000,
    int intervalMs = 5000,
  }) async {
    final deadline = DateTime.now().millisecondsSinceEpoch + timeoutMs;
    while (DateTime.now().millisecondsSinceEpoch < deadline) {
      final done = await confirmPayment(refCode);
      if (done) return true;
      await Future.delayed(Duration(milliseconds: intervalMs));
    }
    return false;
  }
}
