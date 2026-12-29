class ApiConfig {
  // عدّل هذا الرابط فقط عندما يُرفع الباك إند على سيرفر إنتاجي
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  static const Duration timeout = Duration(seconds: 20);
}
