
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class AdRewardService {
  static const String _challengeUrl =
      'https://site--rayid-pay-backend--ty622yc4dpnn.code.run/ads/reward/challenge';

  static Future<String> createChallenge() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    final idToken = await user.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    final response = await http
        .post(
          Uri.parse(_challengeUrl),
          headers: {
            'Authorization': 'Bearer $idToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(response.body);

    if (decoded is! Map) {
      throw Exception('استجابة الخادم غير صالحة');
    }

    final data = Map<String, dynamic>.from(decoded);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'تعذر إنشاء تحدي المكافأة',
      );
    }

    final customData = data['customData'];

    if (customData is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(customData)) {
      throw Exception('رمز التحدي المستلم غير صالح');
    }

    return customData;
  }
}
