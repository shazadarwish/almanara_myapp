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

  // رصيد المحفظة الإلكترونية للمستعير (ل.س) + سجل الحركات
  double walletBalance = 5000;
  final List<WalletTransaction> walletTransactions = [];

  List<String> categories = [
    'الكل',
    'برمجة وحاسوب',
    'روايات',
    'علوم',
    'أدب',
    'تاريخ',
  ];

  List<Book> books = [
    Book(
      id: 'b1',
      title: 'مقدمة في هندسة البرمجيات',
      author: 'د. أحمد خليل',
      category: 'برمجة وحاسوب',
      quantity: 5,
      price: 1500,
      description: 'مرجع شامل في هندسة البرمجيات والأنظمة البرمجية وتصميم قواعد البيانات.',
      imageAsset: 'assets/images/ab2',
    ),
    Book(
      id: 'b2',
      title: 'تطوير تطبيقات الموبايل بـ Flutter',
      author: 'م. سارة العلي',
      category: 'برمجة وحاسوب',
      quantity: 4,
      price: 2000,
      description:
          'دليل عملي لبناء تطبيقات أندرويد و iOS احترافية باستخدام Flutter.',
      imageAsset: 'assets/images/ab3',
    ),
    Book(
      id: 'b3',
      title: 'أرض زيكولا',
      author: 'عمرو عبد الحميد',
      category: 'روايات',
      quantity: 8,
      price: 1000,
      description:
          'رواية خيالية مشوقة تدور أحداثها في أرض يتعامل أهلها بوحدات الذكاء.',
      imageAsset: 'assets/images/ab1',
    ),
    Book(
      id: 'b4',
      title: 'موجز تاريخ الزمن',
      author: 'ستيفن هوكينج',
      category: 'علوم',
      quantity: 3,
      price: 2500,
      description:
          'شرح مبسط لنظريات الفيزياء الحديثة والثقوب السوداء وأصل الكون.',
      imageAsset: 'assets/images/ab4',
    ),
  ];

  List<BorrowOrder> orders = [
    BorrowOrder(
      id: '1042',
      bookId: 'b1',
      bookTitle: 'مقدمة في هندسة البرمجيات',
      returnDate: '2027/01/15',
      status: 'قيد التحضير',
      paymentStatus: 'غير مدفوع',
      location: 'دمشق - البرامكة',
      orderDate: DateTime(2026, 12, 20),
    ),
  ];

  List<AppNotification> notifications = [
    AppNotification(
      title: 'تذكير بموعد الإرجاع',
      body: 'متبقي 3 أيام لإرجاع كتاب "مقدمة في هندسة البرمجيات".',
      time: 'منذ ساعتين',
    ),
    AppNotification(
      title: 'طلب استعارة جديد',
      body: 'وصل طلب استعارة رقم #1042 بانتظار المراجعة.',
      time: 'اليوم 10:30 ص',
    ),
  ];

  String tr(String ar, String en) => isArabic ? ar : en;

  Map<String, String> _authHeaders({bool jsonBody = false}) => {
    'Accept': 'application/json',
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

  void toggleLanguage() {
    updateLanguageApi(!isArabic);
  }

  Future<void> updateLanguageApi(bool arabic) async {
    isArabic = arabic;
    notifyListeners();

    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/profile/language');
      await http
          .put(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'preferred_language': arabic ? 'ar' : 'en'}),
          )
          .timeout(ApiConfig.timeout);
    } catch (_) {
      // نبقي اللغة المحدّثة محلياً إذا لم يكن المسار مفعلاً في الباك إند
    }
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

    final userPhone = (session.user['phone'] ?? fallbackPhone)
        .toString()
        .trim();
    final userName = (session.user['name'] ?? fallbackName).toString().trim();

    currentUserPhone = userPhone;
    currentUserName = userName;
    isLoggedIn = true;
  }

  Future<void> fetchMeApi() async {
    if (!hasToken) return;

    isAuthLoading = true;
    authError = null;
    notifyListeners();

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/user');
      final response = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final userMap = decoded is Map<String, dynamic>
            ? (decoded['user'] is Map<String, dynamic>
                  ? decoded['user'] as Map<String, dynamic>
                  : (decoded['data'] is Map<String, dynamic>
                        ? decoded['data'] as Map<String, dynamic>
                        : decoded))
            : <String, dynamic>{};

        currentUser = userMap;
        currentUserName = (userMap['name'] ?? currentUserName)
            .toString()
            .trim();
        currentUserPhone = (userMap['phone'] ?? currentUserPhone)
            .toString()
            .trim();

        final lang = (userMap['preferred_language'] ?? '').toString().trim();
        if (lang == 'ar') isArabic = true;
        if (lang == 'en') isArabic = false;
      }
    } catch (_) {
      // نبقي البيانات المحلية إذا فشل الجلب المؤقت
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  // إنشاء حساب جديد فعلي عبر API وحفظه في قاعدة بيانات Laravel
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

  // تسجيل الدخول الفعلي عبر API (phone + password)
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
      return true;
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  // تسجيل الخروج الفعلي عبر API + تنظيف الجلسة محلياً
  Future<void> logoutApi() async {
    isAuthLoading = true;
    authError = null;
    notifyListeners();

    try {
      await _authApi.logout(authToken ?? '');
    } catch (_) {
      // نكمل مسح الجلسة محلياً حتى لو انتهت صلاحية التوكن على السيرفر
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
  }

  // دوال مساعدة متوافقة مع أي شاشة قديمة تستدعيها بشكل متزامن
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

  void toggleFavorite(String bookId) {
    final index = books.indexWhere((b) => b.id == bookId);
    if (index != -1) {
      books[index].isFavorite = !books[index].isFavorite;
      notifyListeners();
    }
  }

  void addBook(Book book) {
    books.insert(0, book);
    notifyListeners();
  }

  // شحن رصيد المحفظة الإلكترونية + تسجيل الحركة (محلياً)
  void topUpWallet(double amount) {
    if (amount <= 0) return;
    walletBalance += amount;
    walletTransactions.insert(
      0,
      WalletTransaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: tr('شحن المحفظة', 'Wallet Top-up'),
        amount: amount,
        date: DateTime.now(),
        type: 'topup',
      ),
    );
    notifications.insert(
      0,
      AppNotification(
        title: tr('شحن المحفظة الإلكترونية', 'Wallet Top-up'),
        body: tr(
          'تم إضافة ${amount.toInt()} ل.س إلى رصيدك. الرصيد الحالي: ${walletBalance.toInt()} ل.س.',
          'Added ${amount.toInt()} SYP. Balance: ${walletBalance.toInt()} SYP.',
        ),
        time: tr('الآن', 'Now'),
      ),
    );
    notifyListeners();
  }

  // إرسال طلب الاستعارة مع التحقق والخصم من المحفظة عند الدفع الإلكتروني
  // تُرجع null عند النجاح، أو رسالة خطأ إذا كان الرصيد غير كافٍ
  String? placeOrder(
    Book book,
    String returnDate,
    String location,
    String paymentMethod,
  ) {
    final bool isWalletPayment = paymentMethod == 'دفع إلكتروني';
    if (isWalletPayment && walletBalance < book.price) {
      return tr(
        'رصيد المحفظة غير كافٍ (${walletBalance.toInt()} ل.س). يرجى شحن رصيدك من الملف الشخصي.',
        'Insufficient wallet balance (${walletBalance.toInt()} SYP). Please top up in Profile.',
      );
    }

    final orderId = (1043 + orders.length).toString();

    if (isWalletPayment) {
      walletBalance -= book.price;
      walletTransactions.insert(
        0,
        WalletTransaction(
          id: 'tx_$orderId',
          title: tr('استعارة #$orderId', 'Borrow #$orderId'),
          amount: -book.price,
          date: DateTime.now(),
          type: 'order',
        ),
      );
    }

    orders.insert(
      0,
      BorrowOrder(
        id: orderId,
        bookId: book.id,
        bookTitle: book.title,
        returnDate: returnDate,
        location: location,
        paymentStatus: isWalletPayment ? 'مدفوع' : 'غير مدفوع',
        orderDate: DateTime.now(),
      ),
    );

    final walletNote = isWalletPayment
        ? ' (تم خصم ${book.price.toInt()} ل.س من المحفظة)'
        : '';

    notifications.insert(
      0,
      AppNotification(
        title: tr('طلب استعارة جديد #$orderId', 'New Order #$orderId'),
        body: tr(
          'تم طلب استعارة كتاب "${book.title}" - موعد الإرجاع: $returnDate$walletNote',
          'Borrow request for "${book.title}" - Return: $returnDate',
        ),
        time: tr('الآن', 'Now'),
      ),
    );
    notifyListeners();
    return null;
  }

  // تعديل حالة الطلب وتعديل الكمية أوتوماتيكياً عند "تم الإرسال"
  void updateOrderStatus(String orderId, String newStatus) {
    final orderIdx = orders.indexWhere((o) => o.id == orderId);
    if (orderIdx == -1) return;
    final order = orders[orderIdx];
    final oldStatus = order.status;
    order.status = newStatus;
    if (newStatus == 'تم الإرسال' && oldStatus != 'تم الإرسال') {
      final bookIdx = books.indexWhere((b) => b.id == order.bookId);
      if (bookIdx != -1 && books[bookIdx].quantity > 0) {
        books[bookIdx].quantity -= 1;
      }
      notifications.insert(
        0,
        AppNotification(
          title: tr('تم إرسال طلبك #$orderId', 'Order #$orderId Dispatched'),
          body: tr(
            'كتاب "${order.bookTitle}" في طريقه إليك. تم تحديث الكمية تلقائياً.',
            'Book "${order.bookTitle}" is on its way. Stock updated.',
          ),
          time: tr('الآن', 'Now'),
        ),
      );
    }
    notifyListeners();
  }

  void togglePaymentStatus(String orderId) {
    final orderIdx = orders.indexWhere((o) => o.id == orderId);
    if (orderIdx != -1) {
      orders[orderIdx].paymentStatus = orders[orderIdx].paymentStatus == 'مدفوع'
          ? 'غير مدفوع'
          : 'مدفوع';
      notifyListeners();
    }
  }

  // ================= ربط الكتالوج والطلبات والإشعارات مع Laravel API =================

  Future<void> fetchBooksApi({String? search, String? category}) async {
    try {
      final query = <String, String>{};
      if (search != null && search.trim().isNotEmpty) {
        query['search'] = search.trim();
      }
      if (category != null && category.isNotEmpty && category != 'الكل') {
        query['category'] = category;
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/books')
          .replace(queryParameters: query.isEmpty ? null : query);

      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        books = list.whereType<Map<String, dynamic>>().map((m) {
          return Book(
            id: (m['id'] ?? '').toString(),
            title: (m['title'] ?? '').toString(),
            author: (m['author'] ?? '').toString(),
            category: (m['category'] ?? 'الكل').toString(),
            quantity: int.tryParse((m['quantity'] ?? 0).toString()) ?? 0,
            price: double.tryParse((m['price'] ?? 0).toString()) ?? 0,
            description: (m['description'] ?? '').toString(),
            imageAsset: (m['image_asset'] ?? m['image'] ?? 'assets/images/ab1')
                .toString(),
            isFavorite: m['is_favorite'] == true || m['is_favorite'] == 1,
          );
        }).toList();
        notifyListeners();
      }
    } catch (_) {
      // نبقي القائمة الحالية كـ fallback إذا تعذر الاتصال
    }
  }

  Future<void> fetchOrdersApi() async {
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/orders');
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        orders = list.whereType<Map<String, dynamic>>().map((m) {
          final bookMap = m['book'] is Map<String, dynamic>
              ? m['book'] as Map<String, dynamic>
              : const <String, dynamic>{};
          return BorrowOrder(
            id: (m['id'] ?? '').toString(),
            bookId: (m['book_id'] ?? '').toString(),
            bookTitle: (m['book_title'] ?? bookMap['title'] ?? '').toString(),
            returnDate: (m['return_date'] ?? '').toString(),
            status: (m['status'] ?? 'قيد التحضير').toString(),
            paymentStatus: (m['payment_status'] ?? 'غير مدفوع').toString(),
            location: (m['location'] ?? '').toString(),
            orderDate:
                DateTime.tryParse((m['created_at'] ?? '').toString()) ??
                DateTime.now(),
          );
        }).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> fetchNotificationsApi() async {
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/notifications');
      final res = await http
          .get(uri, headers: _authHeaders())
          .timeout(ApiConfig.timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = _extractList(jsonDecode(res.body));
        notifications = list.whereType<Map<String, dynamic>>().map((m) {
          return AppNotification(
            title: (m['title'] ?? '').toString(),
            body: (m['body'] ?? m['message'] ?? '').toString(),
            time: (m['time'] ?? m['created_at'] ?? '').toString(),
          );
        }).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<String?> placeOrderApi(
    Book book,
    String returnDate,
    String location,
    String paymentMethod,
  ) async {
    final bool isWalletPayment = paymentMethod == 'دفع إلكتروني';
    if (isWalletPayment && walletBalance < book.price) {
      return tr(
        'رصيد المحفظة غير كافٍ (${walletBalance.toInt()} ل.س). يرجى شحن رصيدك من الملف الشخصي.',
        'Insufficient wallet balance (${walletBalance.toInt()} SYP). Please top up in Profile.',
      );
    }

    if (!hasToken) {
      return placeOrder(book, returnDate, location, paymentMethod);
    }

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/orders');
      final res = await http
          .post(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({
              'book_id': book.id,
              'return_date': returnDate,
              'location': location,
              'payment_method': isWalletPayment ? 'wallet' : 'cash',
            }),
          )
          .timeout(ApiConfig.timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (isWalletPayment) {
          walletBalance -= book.price;
          walletTransactions.insert(
            0,
            WalletTransaction(
              id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
              title: tr('استعارة ${book.title}', 'Borrow ${book.title}'),
              amount: -book.price,
              date: DateTime.now(),
              type: 'order',
            ),
          );
        }
        await Future.wait([fetchOrdersApi(), fetchNotificationsApi()]);
        notifyListeners();
        return null;
      }

      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
      return tr('فشل إرسال الطلب', 'Failed to place order');
    } catch (_) {
      return placeOrder(book, returnDate, location, paymentMethod);
    }
  }

  Future<void> updateOrderStatusApi(String orderId, String newStatus) async {
    updateOrderStatus(orderId, newStatus);
    if (!hasToken) return;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/status');
      await http
          .patch(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'status': newStatus}),
          )
          .timeout(ApiConfig.timeout);
      await fetchBooksApi();
    } catch (_) {}
  }

  Future<void> togglePaymentStatusApi(String orderId) async {
    togglePaymentStatus(orderId);
    if (!hasToken) return;
    final orderIdx = orders.indexWhere((o) => o.id == orderId);
    if (orderIdx == -1) return;
    final order = orders[orderIdx];
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/orders/$orderId/payment');
      await http
          .patch(
            uri,
            headers: _authHeaders(jsonBody: true),
            body: jsonEncode({'payment_status': order.paymentStatus}),
          )
          .timeout(ApiConfig.timeout);
    } catch (_) {}
  }
}

final AppState appState = AppState();
