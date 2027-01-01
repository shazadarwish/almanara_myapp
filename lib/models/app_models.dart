class Book {
  final String id;
  final int? categoryId;
  String title;
  String author;
  String category;
  int quantity; // available_quantity
  int? totalQuantity;
  int? reservedQuantity;
  int? borrowedQuantity;
  bool isAvailable;
  double price; // rental_price
  String description;
  String? imageAsset;
  bool isFavorite;

  Book({
    required this.id,
    this.categoryId,
    required this.title,
    required this.author,
    required this.category,
    required this.quantity,
    this.totalQuantity,
    this.reservedQuantity,
    this.borrowedQuantity,
    this.isAvailable = true,
    required this.price,
    required this.description,
    this.imageAsset,
    this.isFavorite = false,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    final catObj = json['category'];
    final catName = catObj is Map<String, dynamic>
        ? (catObj['name']?.toString() ?? '')
        : (json['category']?.toString() ?? '');
    final availableQty = _toInt(
      json['available_quantity'] ?? json['quantity'],
      fallback: 0,
    );
    return Book(
      id: json['id'].toString(),
      categoryId: json['category_id'] != null
          ? _toInt(json['category_id'])
          : (catObj is Map<String, dynamic> && catObj['id'] != null
                ? _toInt(catObj['id'])
                : null),
      title: json['title']?.toString() ?? '',
      author: json['author']?.toString() ?? '',
      category: catName,
      quantity: availableQty,
      totalQuantity: json['total_quantity'] != null
          ? _toInt(json['total_quantity'])
          : null,
      reservedQuantity: json['reserved_quantity'] != null
          ? _toInt(json['reserved_quantity'])
          : null,
      borrowedQuantity: json['borrowed_quantity'] != null
          ? _toInt(json['borrowed_quantity'])
          : null,
      isAvailable: json['is_available'] is bool
          ? json['is_available'] as bool
          : availableQty > 0,
      price: _toDouble(json['rental_price'] ?? json['price'], fallback: 0),
      description: json['description']?.toString() ?? '',
      imageAsset: json['image_asset']?.toString() ?? json['image']?.toString(),
      isFavorite: json['is_favorite'] == true || json['is favorite'] == true,
    );
  }
}

class Borrower {
  final int id;
  final String name;
  final String phone;
  final double balance;

  Borrower({
    required this.id,
    required this.name,
    required this.phone,
    required this.balance,
  });

  factory Borrower.fromJson(Map<String, dynamic> json) {
    return Borrower(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      balance: _toDouble(json['balance'], fallback: 0),
    );
  }
}

class BorrowOrderItem {
  final String id;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final double priceAtRequest;
  final String expectedReturnDate;
  final String? actualReturnDate;
  final String itemStatus;
  final String itemStatusLabel;
  final bool isOverdue;

  BorrowOrderItem({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.priceAtRequest,
    required this.expectedReturnDate,
    this.actualReturnDate,
    required this.itemStatus,
    required this.itemStatusLabel,
    this.isOverdue = false,
  });

  factory BorrowOrderItem.fromJson(Map<String, dynamic> json) {
    final book = json['book'] is Map<String, dynamic>
        ? json['book'] as Map<String, dynamic>
        : <String, dynamic>{};
    return BorrowOrderItem(
      id: json['id'].toString(),
      bookId: (book['id'] ?? json['book_id'] ?? '').toString(),
      bookTitle: (book['title'] ?? json['book_title'] ?? '').toString(),
      bookAuthor: (book['author'] ?? '').toString(),
      priceAtRequest: _toDouble(json['price_at_request'], fallback: 0),
      expectedReturnDate: json['expected_return_date']?.toString() ?? '',
      actualReturnDate: json['actual_return_date']?.toString(),
      itemStatus: json['item_status']?.toString() ?? 'borrowed',
      itemStatusLabel: json['item_status_label']?.toString() ?? '',
      isOverdue: json['is_overdue'] == true,
    );
  }
}

class PaymentInfo {
  final String id;
  final double amount;
  final String paymentMethod;
  final String paymentMethodLabel;
  final String paymentStatus; // paid | unpaid
  final String paymentStatusLabel;
  final String? paymentNote;

  PaymentInfo({
    required this.id,
    required this.amount,
    required this.paymentMethod,
    required this.paymentMethodLabel,
    required this.paymentStatus,
    required this.paymentStatusLabel,
    this.paymentNote,
  });

  factory PaymentInfo.fromJson(Map<String, dynamic> json) {
    return PaymentInfo(
      id: json['id'].toString(),
      amount: _toDouble(json['amount'], fallback: 0),
      paymentMethod: json['payment_method']?.toString() ?? 'wallet',
      paymentMethodLabel: json['payment_method_label']?.toString() ?? '',
      paymentStatus: json['payment_status']?.toString() ?? 'unpaid',
      paymentStatusLabel: json['payment_status_label']?.toString() ?? '',
      paymentNote: json['payment_note']?.toString(),
    );
  }
}

class BorrowOrder {
  final String id;
  final String bookId;
  final String bookTitle;
  final String returnDate;
  String status; // sent | received | returned | cancelled
  String? statusLabel;
  String paymentStatus; // paid | unpaid
  final String location; // delivery_address
  final String? locationDetails;
  final double totalAmount;
  final DateTime orderDate;
  final List<BorrowOrderItem> items;
  final PaymentInfo? payment;
  final String? borrowerName;
  final String? borrowerPhone;

  BorrowOrder({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.returnDate,
    this.status = 'sent',
    this.statusLabel,
    this.paymentStatus = 'unpaid',
    required this.location,
    this.locationDetails,
    this.totalAmount = 0,
    required this.orderDate,
    this.items = const [],
    this.payment,
    this.borrowerName,
    this.borrowerPhone,
  });

  factory BorrowOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? json['items'] as List : const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(BorrowOrderItem.fromJson)
        .toList();
    final firstItem = items.isNotEmpty ? items.first : null;
    final paymentJson = json['payment'] is Map<String, dynamic>
        ? json['payment'] as Map<String, dynamic>
        : null;
    final payment = paymentJson != null
        ? PaymentInfo.fromJson(paymentJson)
        : null;
    final borrowerJson = json['borrower'] is Map<String, dynamic>
        ? json['borrower'] as Map<String, dynamic>
        : null;

    final address =
        json['delivery_address']?.toString() ??
        json['location']?.toString() ??
        '';
    final details = json['location_details']?.toString();
    final fullLocation = (details != null && details.isNotEmpty)
        ? '$address - $details'
        : address;

    final firstTitle =
        firstItem?.bookTitle ?? json['book_title']?.toString() ?? '';

    return BorrowOrder(
      id: json['id'].toString(),
      bookId: firstItem?.bookId ?? json['book_id']?.toString() ?? '',
      bookTitle: items.length > 1 ? '￼{items.length - 1})' : firstTitle,
      returnDate:
          firstItem?.expectedReturnDate ??
          json['return_date']?.toString() ??
          '',
      status: json['status']?.toString() ?? 'sent',
      statusLabel: json['status_label']?.toString(),
      paymentStatus:
          payment?.paymentStatus ??
          json['payment_status']?.toString() ??
          'unpaid',
      location: fullLocation,
      locationDetails: details,
      totalAmount: _toDouble(
        json['total_amount'] ?? payment?.amount,
        fallback: 0,
      ),
      orderDate:
          DateTime.tryParse(
            (json['created_at'] ?? json['created at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      items: items,
      payment: payment,
      borrowerName: borrowerJson?['name']?.toString(),
      borrowerPhone: (borrowerJson?['phone'] ?? json['phone'])?.toString(),
    );
  }
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String time;
  final String? type;
  final int? borrowingRequestId;
  final DateTime? readAt;

  AppNotification({
    this.id = '',
    required this.title,
    required this.body,
    required this.time,
    this.type,
    this.borrowingRequestId,
    this.readAt,
  });

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      time: json['created_at']?.toString() ?? json['time']?.toString() ?? '',
      type: json['type']?.toString(),
      borrowingRequestId: json['borrowing_request_id'] != null
          ? _toInt(json['borrowing_request_id'])
          : null,
      readAt: json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null,
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _toDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
