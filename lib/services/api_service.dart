import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const _baseUrl = 'https://buildfromideas.ai';
  static const _endpoint = '/api/otp/insert';

  Future<({bool success, String message, int statusCode})> insertOtp(
    String otp,
    String pmsType,
  ) async {
    final url = '$_baseUrl$_endpoint';
    final body = jsonEncode({
      'pms_type': pmsType,
      'otp': otp,
    });

    _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    _log('📤 REQUEST [$pmsType]');
    _log('URL    : $url');
    _log('Body   : $body');
    _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 10));

      _log('📥 RESPONSE [$pmsType]');
      _log('Status : ${response.statusCode}');
      _log('Body   : ${response.body}');
      _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      final data = jsonDecode(response.body);
      final success = data['success'] == true;
      final message = data['message']?.toString() ?? 'No message';

      _log(success ? '✅ [$pmsType] Success: $message' : '❌ [$pmsType] Failed: $message');

      return (success: success, message: message, statusCode: response.statusCode);
    } catch (e) {
      _log('💥 [$pmsType] ERROR: $e');
      _log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return (success: false, message: e.toString(), statusCode: 0);
    }
  }

  void _log(String msg) {
    // ignore: avoid_print
    if (kDebugMode) print('[API] $msg');
  }
}
