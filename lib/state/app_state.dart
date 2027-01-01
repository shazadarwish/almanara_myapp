import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/app_models.dart';
import '../services/auth_service.dart';

class WalletTransaction {
  final String id;
  final String title;
  final double amount; // موجب للشحن، سالب للخصم
  final DateTime date;
  final String type; // 'topup' أو 'order'
  WalletTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
  });
}

class AppState extends ChangeNotifier {
  final AuthApiService _authApi = AuthApiService();
  bool isArabic = true;
  bool isLoggedIn = false;
  bool isLibrarian = false;
  String currentUserPhone = '';
  String currentUserName = '';
  // حالة المصادقة مع Laravel Sanctum
  String? authToken;
  Map<String, dynamic>? currentUser;
  bool isAuthLoading = false;
  String? authError;
  bool get hasToken => authToken != null && authToken!.isNotEmpty;
  // رصيد المحفظة (يُحدّث من الباك إند عبر /profile أو /wallet أو /wallets/top-up)
  double walletBalance = 0;
  final List<WalletTransaction> walletTransactions = [];
  List<Borrower> borrowers = [];
  List<String> categories = [
    'الكل',
    'برمجة وحاسوب',
    'روايات',
    'علوم',
    'أدب',
    'تاريخ',
  ];
  final Map<String, int> categoryIdsByName = {};
  List<Book> books = [];
  List<BorrowOrder> orders = [];
  List<AppNotification> notifications = [];
  Map<String, dynamic>? ownerReport;
  Map<String, dynamic>? borrowerReport;
  String tr(String ar, String en) => isArabic ? ar : en;
  Map<String, String> _authHeaders({bool jsonBody = false}) => {
    'Accept': 'application/json',
    'Accept-Language': isArabic ? 'ar' : 'en',
    if (jsonBody) 'Content-Type': 'application/json',
    if (hasToken) 'Authorization': 'Bearer $authToken',
  };
  List<dynamic> _extractList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      if (decoded['data'] is List) return decoded['data'] as List;
      if (decoded['data'] is Map && (decoded['data'] as Map)['data'] is List) {
        return (decoded['data'] as Map)['data'] as List;
      }
    }
    return const [];
  }

  String extractErrorMessage(http.Response res, String fallback) {
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final errors = decoded['errors'];
        if (errors is Map<String, dynamic>) {
          for (final entry in errors.entries) {
            final val = entry.value;
            if (val is List && val.isNotEmpty) {
              return val.first.toString();
            }
          }
        }
        if (decoded['message'] != null &&
            decoded['message'].toString().trim().isNotEmpty) {
          return decoded['message'].toString();
        }
      }
    } catch (_) {}
    return fallback;
  }

  void _handleUnauthorizedIfNeeded(int statusCode) {
    if (statusCode == 401) {
      _clearLocalSession();
      notifyListeners();
    }
  }

  void toggleLanguage() {
    updateLanguageApi(!isArabic);
  }

  Future<void> updateLanguageApi(bool arabic) async {
    isArabic = arabic;
    notifyListeners();
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/profile');
      final res = await http
          .put(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'preferred_language': arabic ? 'ar' : 'en'}),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
    } catch (_) {}
  }

  void _applySession(
    AuthSession session, {
    required String fallbackPhone,
    required String fallbackName,
    bool fallbackLibrarian = false,
  }) {
    authToken = session.token;
    currentUser = session.user;
    final roleValue =
        (session.user['role'] ??
                session.user['type'] ??
                session.user['account_type'] ??
                '')
            .toString()
            .toLowerCase();
    isLibrarian =
        roleValue.contains('librarian') ||
        roleValue.contains('admin') ||
        roleValue.contains('owner') ||
        fallbackLibrarian;

    currentUserPhone = (session.user['phone'] ?? fallbackPhone)
        .toString()
        .trim();
    currentUserName = (session.user['name'] ?? fallbackName).toString().trim();

    if (session.user['balance'] != null) {
      walletBalance =
          double.tryParse(session.user['balance'].toString()) ?? walletBalance;
    }

    final lang = (session.user['preferred_language'] ?? '').toString().trim();
    if (lang == 'ar') isArabic = true;
    if (lang == 'en') isArabic = false;
    isLoggedIn = true;
  }

  Future<void> fetchMeApi() async {
    if (!hasToken) return;
    isAuthLoading = true;
    authError = null;
    notifyListeners();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/profile');
      final response = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);

      _handleUnauthorizedIfNeeded(response.statusCode);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final userMap = decoded is Map<String, dynamic>
            ? (decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : decoded)
            : <String, dynamic>{};

        currentUser = userMap;
        currentUserName = (userMap['name'] ?? currentUserName)
            .toString()
            .trim();
        currentUserPhone = (userMap['phone'] ?? currentUserPhone)
            .toString()
            .trim();

        if (userMap['balance'] != null) {
          walletBalance =
              double.tryParse(userMap['balance'].toString()) ?? walletBalance;
        }

        final roleValue = (userMap['role'] ?? '').toString().toLowerCase();
        if (roleValue.isNotEmpty) {
          isLibrarian =
              roleValue == 'owner' ||
              roleValue == 'admin' ||
              roleValue == 'librarian';
        }

        final lang = (userMap['preferred_language'] ?? '').toString().trim();
        if (lang == 'ar') isArabic = true;
        if (lang == 'en') isArabic = false;
      }
    } catch (_) {
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  // ================= المحفظة والشحن (إدارة المدير فقط) =================
  Future<void> fetchWalletApi() async {
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/wallet');
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        final data = decoded is Map<String, dynamic>
            ? (decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : decoded)
            : <String, dynamic>{};
        final rawBalance = data['balance'] ?? data['wallet_balance'];
        if (rawBalance != null) {
          walletBalance =
              double.tryParse(rawBalance.toString()) ?? walletBalance;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> fetchBorrowersApi({String? search, int page = 1}) async {
    if (!hasToken) return;
    try {
      final query = <String, String>{'page': page.toString()};
      if (search != null && search.trim().isNotEmpty) {
        query['search'] = search.trim();
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/borrowers')
          .replace(queryParameters: query);
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        borrowers = list.whereType<Borrower>().toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<String?> topUpWalletApi(int userId, double amount) async {
    if (!hasToken) return tr('يرجى تسجيل الدخول', 'Please login');
    if (amount <= 0) return tr('المبلغ غير صالح', 'Invalid amount');
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/wallets/top-up');
      final res = await http
          .post(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'user_id': userId, 'amount': amount}),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        double? newBalance;
        try {
          final decoded = jsonDecode(res.body);
          if (decoded is Map<String, dynamic> &&
              decoded['data'] is Map<String, dynamic>) {
            final rawNew =
                (decoded['data'] as Map<String, dynamic>)['new_balance'];
            if (rawNew != null) {
              newBalance = double.tryParse(rawNew.toString());
            }
          }
        } catch (_) {}
        final currentUserId = int.tryParse(
          (currentUser?['id'] ?? '').toString(),
        );
        if (currentUserId != null &&
            currentUserId == userId &&
            newBalance != null) {
          walletBalance = newBalance;
          notifyListeners();
        }

        walletTransactions.insert(
          0,
          WalletTransaction(
            id: 'topup_${userId}_${DateTime.now().millisecondsSinceEpoch}',
            title: tr('شحن رصيد مستعير #$userId', 'Top-up borrower #$userId'),
            amount: amount,
            date: DateTime.now(),
            type: 'topup',
          ),
        );

        await Future.wait([
          fetchWalletApi(),
          fetchBorrowersApi(),
          fetchNotificationsApi(),
        ]);
        return null;
      }
      return extractErrorMessage(res, tr('فشل شحن الرصيد', 'Top-up failed'));
    } catch (e) {
      return e.toString();
    }
  }

  Future<bool> registerApi({
    required String name,
    required String phone,
    required String password,
    bool fallbackLibrarian = false,
  }) async {
    isAuthLoading = true;
    authError = null;
    notifyListeners();
    try {
      final AuthSession session = await _authApi.register(
        name: name,
        phone: phone,
        password: password,
        preferredLanguage: isArabic ? 'ar' : 'en',
      );
      _applySession(
        session,
        fallbackPhone: phone,
        fallbackName: name,
        fallbackLibrarian: fallbackLibrarian,
      );
      return true;
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginApi({
    required String phone,
    required String password,
    bool fallbackLibrarian = false,
  }) async {
    isAuthLoading = true;
    authError = null;
    notifyListeners();
    try {
      final AuthSession session = await _authApi.login(
        phone: phone,
        password: password,
      );
      _applySession(
        session,
        fallbackPhone: phone,
        fallbackName: '',
        fallbackLibrarian: fallbackLibrarian,
      );
      await Future.wait([
        fetchMeApi(),
        fetchWalletApi(),
        fetchCategoriesApi(),
        fetchOrdersApi(),
        fetchNotificationsApi(),
        if (isLibrarian) fetchBorrowersApi(),
      ]);
      return true;
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<void> logoutApi() async {
    isAuthLoading = true;
    authError = null;
    notifyListeners();
    try {
      await _authApi.logout(authToken ?? '');
    } catch (_) {
    } finally {
      _clearLocalSession();
      isAuthLoading = false;
      notifyListeners();
    }
  }

  void _clearLocalSession() {
    authToken = null;
    currentUser = null;
    currentUserName = '';
    currentUserPhone = '';
    isLibrarian = false;
    isLoggedIn = false;
    walletBalance = 0;
    borrowers = [];
  }

  // دوال مساعدة متوافقة مع أي شاشة قديمة تستدعيها محلياً
  void login(String phone, bool asLibrarian) {
    currentUserPhone = phone;
    isLibrarian = asLibrarian;
    isLoggedIn = true;
    notifyListeners();
  }

  void logout() {
    _clearLocalSession();
    notifyListeners();
  }

  // ================= التصنيفات والكتب والمفضلة =================
  Future<void> fetchCategoriesApi() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/categories');
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        final names = <String>['الكل'];
        categoryIdsByName.clear();
        for (final item in list.whereType<Map<String, dynamic>>()) {
          final name = (item['name'] ?? '').toString().trim();
          final id = int.tryParse((item['id'] ?? '').toString());
          if (name.isNotEmpty) {
            names.add(name);
            if (id != null) categoryIdsByName[name] = id;
          }
        }
        if (names.length > 1) {
          categories = names;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> fetchBooksApi({
    String? search,
    String? category,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final query = <String, String>{
        'page': page.toString(),
        'per_page': perPage.toString(),
      };
      if (search != null && search.trim().isNotEmpty) {
        query['search'] = search.trim();
      }
      if (category != null &&
          category.isNotEmpty &&
          category != 'الكل' &&
          category != 'All') {
        final catId = categoryIdsByName[category];
        if (catId != null) {
          query['category_id'] = catId.toString();
        }
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/books')
          .replace(queryParameters: query);
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        books = list
            .whereType<Map<String, dynamic>>()
            .map(Book.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> toggleFavoriteApi(Book book) async {
    final nextState = !book.isFavorite;
    book.isFavorite = nextState;
    notifyListeners();
    if (!hasToken) return;
    try {
      final res = nextState
          ? await http
                .post(
                  Uri.parse('${ApiConfig.baseUrl}/favorites'),
                  headers: _authHeaders(jsonBody: true),
                  body: jsonEncode({
                    'book_id': int.tryParse(book.id) ?? book.id,
                  }),
                )
                .timeout(ApiConfig.timeout)
          : await http
                .delete(
                  Uri.parse('{ApiConfig.baseUrl}/favorites/{book.id}'),
                  headers: _authHeaders(),
                )
                .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        book.isFavorite = !nextState;
        notifyListeners();
      }
    } catch (_) {
      book.isFavorite = !nextState;
      notifyListeners();
    }
  }

  // ================= طلبات الاستعارة والإرجاع =================
  Future<void> fetchOrdersApi({String? scope}) async {
    if (!hasToken) return;
    try {
      final query = <String, String>{};
      if (scope != null && scope.isNotEmpty) query['scope'] = scope;
      final uri = Uri.parse('${ApiConfig.baseUrl}/borrowing-requests')
          .replace(queryParameters: query.isEmpty ? null : query);
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        orders = list
            .whereType<Map<String, dynamic>>()
            .map(BorrowOrder.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<String?> placeBorrowRequestApi({
    required Book book,
    required String expectedReturnDate, // YYYY-MM-DD
    required String deliveryAddress,
    String? locationDetails,
    String? paymentNote,
  }) async {
    if (!book.isAvailable || book.quantity <= 0) {
      return tr('الكتاب غير متوفر حالياً', 'Book is currently unavailable');
    }
    if (walletBalance < book.price) {
      return tr(
        'رصيد المحفظة غير كافٍ (${walletBalance.toInt()}). يرجى طلب شحن من المدير.',
        'Insufficient wallet balance (${walletBalance.toInt()}).',
      );
    }
    if (!hasToken) {
      return tr('يرجى تسجيل الدخول أولاً', 'Please login first');
    }
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/borrowing-requests');
      final body = <String, dynamic>{
        'delivery_address': deliveryAddress,
        'payment_method': 'wallet',
        'items': [
          {
            'book_id': int.tryParse(book.id) ?? book.id,
            'expected_return_date': expectedReturnDate,
          },
        ],
      };
      if (locationDetails != null && locationDetails.trim().isNotEmpty) {
        body['location_details'] = locationDetails.trim();
      }
      if (paymentNote != null && paymentNote.trim().isNotEmpty) {
        body['payment_note'] = paymentNote.trim();
      }
      final res = await http
          .post(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);

      _handleUnauthorizedIfNeeded(res.statusCode);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        walletTransactions.insert(
          0,
          WalletTransaction(
            id: 'order_￼{DateTime.now().millisecondsSinceEpoch}',
            title: tr('استعارة ${book.title}', 'Borrow ${book.title}'),
            amount: -book.price,
            date: DateTime.now(),
            type: 'order',
          ),
        );
        await Future.wait([
          fetchOrdersApi(),
          fetchWalletApi(),
          fetchBooksApi(),
          fetchNotificationsApi(),
        ]);
        return null;
      }

      return extractErrorMessage(
        res,
        tr('فشل إرسال طلب الاستعارة', 'Failed to place request'),
      );
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> receiveOrderApi(String orderId) async {
    if (!hasToken) return tr('يرجى تسجيل الدخول', 'Please login');
    try {
      final res = await http
          .put(
            Uri.parse(
              '${ApiConfig.baseUrl}/borrowing-requests/$orderId/receive',
            ),
            headers: _authHeaders(),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await Future.wait([fetchOrdersApi(), fetchNotificationsApi()]);
        return null;
      }
      return extractErrorMessage(
        res,
        tr('تعذر تأكيد الاستلام', 'Failed to confirm receipt'),
      );
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> cancelOrderUnpaidApi(String orderId) async {
    if (!hasToken) return tr('يرجى تسجيل الدخول', 'Please login');
    try {
      final res = await http
          .put(
            Uri.parse(
              '${ApiConfig.baseUrl}/borrowing-requests/$orderId/payment-status',
            ),
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'payment_status': 'unpaid'}),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await Future.wait([
          fetchOrdersApi(),
          fetchWalletApi(),
          fetchBooksApi(),
          fetchNotificationsApi(),
        ]);
        return null;
      }
      return extractErrorMessage(
        res,
        tr('تعذر إلغاء الطلب', 'Failed to cancel order'),
      );
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> requestItemReturnApi(String itemId) async {
    if (!hasToken) return tr('يرجى تسجيل الدخول', 'Please login');
    try {
      final res = await http
          .put(
            Uri.parse(
              '${ApiConfig.baseUrl}/borrowing-request-items/$itemId/request-return',
            ),
            headers: _authHeaders(),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await Future.wait([fetchOrdersApi(), fetchNotificationsApi()]);
        return null;
      }
      return extractErrorMessage(
        res,
        tr('تعذر إرسال طلب الإرجاع', 'Failed to request return'),
      );
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> confirmItemReturnApi(String itemId) async {
    if (!hasToken) return tr('يرجى تسجيل الدخول', 'Please login');
    try {
      final res = await http
          .put(
            Uri.parse(
              '${ApiConfig.baseUrl}/borrowing-request-items/$itemId/return',
            ),
            headers: _authHeaders(),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await Future.wait([
          fetchOrdersApi(),
          fetchBooksApi(),
          fetchNotificationsApi(),
        ]);
        return null;
      }
      return extractErrorMessage(
        res,
        tr('تعذر تأكيد الإرجاع', 'Failed to confirm return'),
      );
    } catch (e) {
      return e.toString();
    }
  }

  // ================= الإشعارات والتقارير =================
  Future<void> fetchNotificationsApi() async {
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/notifications');
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        notifications = list
            .whereType<Map<String, dynamic>>()
            .map(AppNotification.fromJson)
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markNotificationReadApi(String notificationId) async {
    if (!hasToken || notificationId.isEmpty) return;
    try {
      final res = await http
          .put(
            Uri.parse(
              '${ApiConfig.baseUrl}/notifications/$notificationId/read',
            ),
            headers: _authHeaders(),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await fetchNotificationsApi();
      }
    } catch (_) {}
  }

  Future<void> markAllNotificationsReadApi() async {
    if (!hasToken) return;
    try {
      final res = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/notifications/read-all'),
            headers: _authHeaders(),
          )
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        await fetchNotificationsApi();
      }
    } catch (_) {}
  }

  Future<void> fetchReportApi({
    required String from,
    required String to,
  }) async {
    if (!hasToken) return;
    final endpoint = isLibrarian ? 'reports/owner' : 'reports/borrower';
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint')
          .replace(queryParameters: {'from': from, 'to': to});
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);
      _handleUnauthorizedIfNeeded(res.statusCode);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        final data = decoded is Map<String, dynamic>
            ? (decoded['data'] is Map<String, dynamic>
                  ? decoded['data'] as Map<String, dynamic>
                  : decoded)
            : <String, dynamic>{};
        if (isLibrarian) {
          ownerReport = data;
        } else {
          borrowerReport = data;
        }
        notifyListeners();
      }
    } catch (_) {}
  }
}

final AppState appState = AppState();
