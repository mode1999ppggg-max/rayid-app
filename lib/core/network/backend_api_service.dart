
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class BackendApiService {
  static const String baseUrl =
      'https://site--rayid-pay-backend--ty622yc4dpnn.code.run';

  static const Duration requestTimeout = Duration(seconds: 15);

  static Future<Map<String, dynamic>> post({
    required String endpoint,
    required Map<String, dynamic> body,
  }) async {
    if (!endpoint.startsWith('/') ||
        endpoint.startsWith('//') ||
        endpoint.contains('://') ||
        endpoint.contains('..') ||
        endpoint.contains('?') ||
        endpoint.contains('#')) {
      throw ArgumentError('مسار الطلب غير صالح');
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    final String? idToken;

    try {
      idToken = await user.getIdToken();
    } catch (_) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    if (idToken == null || idToken.isEmpty) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    final Uri uri = Uri.parse('$baseUrl$endpoint');

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode(body),
          )
          .timeout(requestTimeout);

      final dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw Exception('استجابة غير صالحة من الخادم');
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('صيغة بيانات الخادم غير صحيحة');
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        final message = decoded['message'];

        throw Exception(
          message is String && message.isNotEmpty
              ? message
              : 'فشل تنفيذ الطلب',
        );
      }

      return decoded;
    } on TimeoutException {
      throw Exception(
        'انتهت مهلة الاتصال بالخادم. حاول مرة أخرى',
      );
    } on http.ClientException {
      throw Exception(
        'تعذر الاتصال بالخادم. تحقق من الإنترنت',
      );
    }
  }

  static Future<Map<String, dynamic>> get({
    required String endpoint,
  }) async {
    if (!endpoint.startsWith('/') ||
        endpoint.startsWith('//') ||
        endpoint.contains('://') ||
        endpoint.contains('..') ||
        endpoint.contains('?') ||
        endpoint.contains('#')) {
      throw ArgumentError('مسار الطلب غير صالح');
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    final String? idToken;

    try {
      idToken = await user.getIdToken();
    } catch (_) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    if (idToken == null || idToken.isEmpty) {
      throw Exception('تعذر التحقق من هوية المستخدم');
    }

    final Uri uri = Uri.parse('$baseUrl$endpoint');

    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
          )
          .timeout(requestTimeout);

      final dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw Exception('استجابة غير صالحة من الخادم');
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('صيغة بيانات الخادم غير صحيحة');
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        final message = decoded['message'];

        throw Exception(
          message is String && message.isNotEmpty
              ? message
              : 'فشل تنفيذ الطلب',
        );
      }

      return decoded;
    } on TimeoutException {
      throw Exception(
        'انتهت مهلة الاتصال بالخادم. حاول مرة أخرى',
      );
    } on http.ClientException {
      throw Exception(
        'تعذر الاتصال بالخادم. تحقق من الإنترنت',
      );
    }
  }
}
