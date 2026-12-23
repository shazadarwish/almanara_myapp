class Book {
  final String id;
  String title;
  String author;
  String category;
  int quantity;
  double price;
  String description;
  String? imageAsset;
  bool isFavorite;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.quantity,
    required this.price,
    required this.description,
    this.imageAsset,
    this.isFavorite = false,
  });
}

class BorrowOrder {
  final String id;
  final String bookId;
  final String bookTitle;
  final String returnDate;
  String status; // قيد التحضير - تم الإرسال - مستلمة
  String paymentStatus; // غير مدفوع - مدفوع
  final String location;
  final DateTime orderDate;

  BorrowOrder({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.returnDate,
    this.status = 'قيد التحضير',
    this.paymentStatus = 'غير مدفوع',
    required this.location,
    required this.orderDate,
  });
}

class AppNotification {
  final String title;
  final String body;
  final String time;

  AppNotification({
    required this.title,
    required this.body,
    required this.time,
  });
}
