import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class BackendApiService {
  static const String baseUrl =
      'https://site--rayid-pay-backend--ty622yc4dpnn.code.run';

  static Future<Map<String, dynamic>> post({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    final idToken = await user.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode(body),
    );

    final dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('استجابة غير صالحة من الخادم');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map<String, dynamic>
            ? decoded['message'] ?? 'فشل تنفيذ الطلب'
            : 'فشل تنفيذ الطلب',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('صيغة بيانات الخادم غير صحيحة');
    }

    return decoded;
  }
}
