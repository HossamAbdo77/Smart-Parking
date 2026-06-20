import 'dart:convert';

import 'package:http/http.dart' as http;

class EmailJSService {
  EmailJSService({
    required this.serviceId,
    required this.templateId,
    required this.userId,
    this.accessToken,
  });

  final String serviceId;
  final String templateId;
  final String userId;
  final String? accessToken;

  static const _baseUrl = 'https://api.emailjs.com/api/v1.0/email/send';

  Future<void> send({
    required String name,
    required String email,
    required String phone,
    required String subject,
    required String message,
  }) async {
    final payload = {
      'service_id': serviceId,
      'template_id': templateId,
      'user_id': userId,
      if (accessToken != null) 'accessToken': accessToken,
      'template_params': {
        'from_name': name,
        'from_email': email,
        'from_phone': phone,
        'subject': subject,
        'message': message,
      },
    };

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('EmailJS error: ${response.statusCode} ${response.body}');
    }
  }
}
