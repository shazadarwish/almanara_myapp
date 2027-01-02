class ApiConfig {
  // عدّل هذا الرابط فقط عندما يُرفع الباك إند على سيرفر إنتاجي
  static const String baseUrl =
      'https://library-borrowing-system1-backend.onrender.com/api';

  // لمحاكي أندرويد استخدم: http://10.0.2.2:8000/api
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8000/api';

  static const Duration timeout = Duration(seconds: 20);

  static Map<String, String> headers({
    String? token,
    bool isArabic = true,
    bool jsonBody = true,
  }) {
    return {
      'Accept': 'application/json',
      'Accept-Language': isArabic ? 'ar' : 'en',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }
}
