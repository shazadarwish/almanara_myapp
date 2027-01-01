import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AuthSession {
  final String token;
  final Map<String, dynamic> user;

  const AuthSession({required this.token, required this.user});
}

class AuthApiService {
  Map<String, String> _headers({String? token, String language = 'ar'}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Accept-Language': language,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<AuthSession> register({
    required String name,
    required String phone,
    required String password,
    String preferredLanguage = 'ar',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/register');
    final response = await http
        .post(
          uri,
          headers: _headers(language: preferredLanguage),
          body: jsonEncode({
            'name': name.trim(),
            'phone': phone.trim(),
            'password': password,
            'password_confirmation': password,
            'preferred_language': preferredLanguage,
          }),
        )
        .timeout(ApiConfig.timeout);

    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, 'فشل إنشاء الحساب'));
    }

    return _parseSession(decoded);
  }

  Future<AuthSession> login({
    required String phone,
    required String password,
    String? deviceName,
    String preferredLanguage = 'ar',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/login');
    final body = <String, dynamic>{
      'phone': phone.trim(),
      'password': password,
      if (deviceName != null && deviceName.trim().isNotEmpty)
        'device_name': deviceName.trim(),
    };

    final response = await http
        .post(
          uri,
          headers: _headers(language: preferredLanguage),
          body: jsonEncode(body),
        )
        .timeout(ApiConfig.timeout);

    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, 'فشل تسجيل الدخول'));
    }

    return _parseSession(decoded);
  }

  Future<void> logout(String token, {String preferredLanguage = 'ar'}) async {
    if (token.isEmpty) return;

    final uri = Uri.parse('${ApiConfig.baseUrl}/logout');
    final response = await http
        .post(
          uri,
          headers: _headers(token: token, language: preferredLanguage),
        )
        .timeout(ApiConfig.timeout);

    if (response.statusCode == 401) return;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = _decodeJson(response);
      throw Exception(_extractErrorMessage(decoded, 'فشل تسجيل الخروج'));
    }
  }

  AuthSession _parseSession(Map<String, dynamic> decoded) {
    final data = decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : decoded;

    final token =
        (data['token'] ?? data['access_token'] ?? decoded['token'] ?? '')
            .toString();

    if (token.isEmpty) {
      throw Exception('لم يتم استلام التوكن من السيرفر');
    }

    final user = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : (data['profile'] is Map<String, dynamic>
              ? data['profile'] as Map<String, dynamic>
              : <String, dynamic>{});

    return AuthSession(token: token, user: user);
  }

  String _extractErrorMessage(Map<String, dynamic> decoded, String fallback) {
    final errors = decoded['errors'];
    if (errors is Map<String, dynamic>) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value != null && value.toString().isNotEmpty) {
          return value.toString();
        }
      }
    }

    final message = decoded['message'];
    if (message != null && message.toString().trim().isNotEmpty) {
      return message.toString();
    }

    return fallback;
  }

  Map<String, dynamic> _decodeJson(http.Response response) {
    if (response.body.isEmpty) return <String, dynamic>{};
    final body = jsonDecode(response.body);
    return body is Map<String, dynamic>
        ? body
        : <String, dynamic>{'data': body};
  }
}
