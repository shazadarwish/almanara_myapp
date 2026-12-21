import 'package:flutter/material.dart';
import '../models/app_models.dart';

class AppState extends ChangeNotifier {
bool isArabic = true;
bool isLoggedIn = false;
bool isLibrarian = false;
String currentUserPhone = '';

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
),
Book(
id: 'b2',
title: 'تطوير تطبيقات الموبايل بـ Flutter',
author: 'م. سارة العلي',
category: 'برمجة وحاسوب',
quantity: 4,
price: 2000,
description: 'دليل عملي لبناء تطبيقات أندرويد و iOS احترافية باستخدام Flutter.',
),
Book(
id: 'b3',
title: 'أرض زيكولا',
author: 'عمرو عبد الحميد',
category: 'روايات',
quantity: 8,
price: 1000,
description: 'رواية خيالية مشوقة تدور أحداثها في أرض يتعامل أهلها بوحدات الذكاء.',
),
Book(
id: 'b4',
title: 'موجز تاريخ الزمن',
author: 'ستيفن هوكينج',
category: 'علوم',
quantity: 3,
price: 2500,
description: 'شرح مبسط لنظريات الفيزياء الحديثة والثقوب السوداء وأصل الكون.',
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

void toggleLanguage() {
isArabic = !isArabic;
notifyListeners();
}

void login(String phone, bool asLibrarian) {
currentUserPhone = phone;
isLibrarian = asLibrarian;
isLoggedIn = true;
notifyListeners();
}

void logout() {
isLoggedIn = false;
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

void placeOrder(Book book, String returnDate, String location, String paymentMethod) {
final orderId = (1043 + orders.length).toString();
orders.insert(
0,
BorrowOrder(
id: orderId,
bookId: book.id,
bookTitle: book.title,
returnDate: returnDate,
location: location,
paymentStatus: paymentMethod == 'دفع إلكتروني' ? 'مدفوع' : 'غير مدفوع',
orderDate: DateTime.now(),
),
);
notifications.insert(
0,
AppNotification(
title: tr('طلب استعارة جديد #$orderId', 'New Order #$orderId'),
body: tr(
'تم طلب استعارة كتاب "${book.title}" - موعد الإرجاع: $returnDate',
'Borrow request for "${book.title}" - Return: $returnDate',
),
time: tr('الآن', 'Now'),
),
);
notifyListeners();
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
orders[orderIdx].paymentStatus =
orders[orderIdx].paymentStatus == 'مدفوع' ? 'غير مدفوع' : 'مدفوع';
notifyListeners();
}
}
}

final AppState appState = AppState();