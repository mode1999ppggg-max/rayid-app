
import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
    if (!_isValidEndpoint(endpoint)) {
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
    if (!_isValidEndpoint(endpoint)) {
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

  static Future<Map<String, dynamic>> delete({
    required String endpoint,
  }) async {
    if (!_isValidEndpoint(endpoint)) {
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
          .delete(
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
      throw Exception('انتهت مهلة الاتصال بالخادم');
    } on http.ClientException {
      throw Exception('تعذر الاتصال بالخادم');
    }
  }

  static bool _isValidEndpoint(String endpoint) {
    return endpoint.startsWith('/') &&
        !endpoint.startsWith('//') &&
        !endpoint.contains('://') &&
        !endpoint.contains('..') &&
        !endpoint.contains('?') &&
        !endpoint.contains('#');
  }

  static Future<void> uploadVideo({
    required String uploadUrl,
    required File videoFile,
    void Function(double progress)? onProgress,
  }) async {
    const int chunkSize = 5 * 1024 * 1024;
    const uploadTimeout = Duration(minutes: 5);

    final uri = Uri.tryParse(uploadUrl);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
      throw Exception('رابط الرفع غير صالح');
    }

    if (!await videoFile.exists()) {
      throw Exception('ملف الفيديو غير موجود');
    }

    final int fileSize = await videoFile.length();

    if (fileSize <= 0 ||
        fileSize > 200 * 1024 * 1024) {
      throw Exception('حجم الفيديو غير مقبول');
    }

    final client = HttpClient();

    try {
      // معرفة آخر نقطة وصل إليها الرفع
      final headRequest = await client.openUrl(
        'HEAD',
        uri,
      );

      headRequest.headers.set(
        'Tus-Resumable',
        '1.0.0',
      );

      final headResponse = await headRequest
          .close()
          .timeout(uploadTimeout);

      final offsetHeader =
          headResponse.headers.value('Upload-Offset');

      final lengthHeader =
          headResponse.headers.value('Upload-Length');

      await headResponse.drain();

      if (headResponse.statusCode != 200 &&
          headResponse.statusCode != 204) {
        throw Exception('تعذر فحص حالة الرفع');
      }

      if (lengthHeader != null &&
          int.tryParse(lengthHeader) != fileSize) {
        throw Exception('حجم الفيديو لا يطابق رابط الرفع');
      }

      int offset = int.tryParse(offsetHeader ?? '') ?? -1;

      if (offset < 0 || offset > fileSize) {
        throw Exception('نقطة استكمال الرفع غير صالحة');
      }

      onProgress?.call(offset / fileSize);

      // رفع الفيديو على أجزاء
      while (offset < fileSize) {
        final int remaining = fileSize - offset;

        final int currentChunk =
            remaining < chunkSize ? remaining : chunkSize;

        final patchRequest = await client.openUrl(
          'PATCH',
          uri,
        );

        patchRequest.headers.set(
          'Tus-Resumable',
          '1.0.0',
        );

        patchRequest.headers.set(
          'Upload-Offset',
          '$offset',
        );

        patchRequest.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/offset+octet-stream',
        );

        patchRequest.contentLength = currentChunk;

        await patchRequest
            .addStream(
              videoFile.openRead(
                offset,
                offset + currentChunk,
              ),
            )
            .timeout(uploadTimeout);

        final response = await patchRequest
            .close()
            .timeout(uploadTimeout);

        final newOffsetHeader =
            response.headers.value('Upload-Offset');

        await response.drain();

        if (response.statusCode != 204) {
          throw Exception('فشل رفع جزء من الفيديو');
        }

        final int newOffset =
            int.tryParse(newOffsetHeader ?? '') ?? -1;

        if (newOffset != offset + currentChunk) {
          throw Exception('تعذر تأكيد تقدم رفع الفيديو');
        }

        offset = newOffset;

        onProgress?.call(offset / fileSize);
      }
    } on TimeoutException {
      throw Exception('انتهت مهلة رفع الفيديو. حاول مجدداً');
    } on SocketException {
      throw Exception('انقطع الاتصال بالإنترنت');
    } finally {
      client.close(force: true);
    }
  }
}
