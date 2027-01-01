import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class BookDetailsScreen extends StatefulWidget {
  final Book book;
  const BookDetailsScreen({super.key, required this.book});

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  final TextEditingController _locationController = TextEditingController(
    text: 'دمشق - البرامكة',
  );
  String _returnDate = '2027/01/15';
  String _paymentMethod = 'الدفع عند الاستلام';

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final bool isOnline = _paymentMethod == 'دفع إلكتروني';
        final bool hasEnoughBalance = appState.walletBalance >= book.price;

        return Scaffold(
          appBar: AppBar(
            title: Text(appState.tr('تفاصيل الكتاب', 'Book Details')),
            actions: [
              IconButton(
                icon: Icon(
                  book.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: AppColors.primaryOrange,
                ),
                onPressed: () => appState.toggleFavoriteApi(book),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 140,
                    height: 180,
                    decoration: BoxDecoration(
                      color: AppColors.lightOrange,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      size: 70,
                      color: AppColors.primaryOrange,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  book.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${book.author} • ${book.category}',
                  style: const TextStyle(color: AppColors.textGrey),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Chip(
                      backgroundColor: AppColors.lightOrange,
                      label: Text(
                        appState.tr(
                          'السعر: ${book.price.toInt()} ل.س',
                          'Price: ${book.price.toInt()} SYP',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(
                        appState.tr(
                          'المتوفر: ${book.quantity}',
                          'Available: ${book.quantity}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  book.description,
                  style: const TextStyle(
                    color: AppColors.textGrey,
                    height: 1.5,
                  ),
                ),
                const Divider(height: 30),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime(2027, 1, 15),
                      firstDate: DateTime(2026, 12, 22),
                      lastDate: DateTime(2028, 12, 31),
                    );
                    if (picked != null) {
                      setState(() {
                        _returnDate =
                            '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${appState.tr('موعد الإرجاع:', 'Return Date:')} $_returnDate',
                        ),
                        const Icon(
                          Icons.calendar_today,
                          color: AppColors.primaryOrange,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _locationController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(
                      Icons.location_on_outlined,
                      color: AppColors.primaryOrange,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primaryOrange,
                        title: Text(
                          appState.tr('عند الاستلام', 'Cash'),
                          style: const TextStyle(fontSize: 13),
                        ),
                        value: 'الدفع عند الاستلام',
                        groupValue: _paymentMethod,
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primaryOrange,
                        title: Text(
                          appState.tr('دفع إلكتروني', 'Online'),
                          style: const TextStyle(fontSize: 13),
                        ),
                        value: 'دفع إلكتروني',
                        groupValue: _paymentMethod,
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                    ),
                  ],
                ),
                if (isOnline) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: hasEnoughBalance
                          ? Colors.white
                          : Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasEnoughBalance
                            ? AppColors.primaryOrange.withValues(alpha: 0.4)
                            : Colors.red.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          color: hasEnoughBalance
                              ? AppColors.primaryOrange
                              : Colors.red,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appState.tr(
                                  'رصيد المحفظة: ${appState.walletBalance.toInt()} ل.س',
                                  'Wallet Balance: ${appState.walletBalance.toInt()} SYP',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                hasEnoughBalance
                                    ? appState.tr(
                                        'سيتم خصم ${book.price.toInt()} ل.س عند الإرسال.',
                                        '${book.price.toInt()} SYP will be deducted.',
                                      )
                                    : appState.tr(
                                        'الرصيد غير كافٍ. اشحن المحفظة من الملف الشخصي.',
                                        'Insufficient balance. Top up in Profile.',
                                      ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: hasEnoughBalance
                                      ? AppColors.textGrey
                                      : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: book.quantity <= 0
                        ? null
                        : () async {
                            final parsedDate = DateTime.tryParse(
                              _returnDate.replaceAll('/', '-').trim(),
                            );
                            final formattedDate = parsedDate != null
                                ? '${parsedDate.year.toString().padLeft(4, '0')}-'
                                      '${parsedDate.month.toString().padLeft(2, '0')}-'
                                      '${parsedDate.day.toString().padLeft(2, '0')}'
                                : _returnDate.trim();

                            final error = await appState.placeBorrowRequestApi(
                              book: book,
                              expectedReturnDate: formattedDate,
                              deliveryAddress: _locationController.text.trim(),
                              // locationDetails: _detailsController.text.trim(), // فعّلها إذا كان عندك متحكم تفاصيل
                            );

                            if (!context.mounted) return;

                            if (error != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.red,
                                  content: Text(error),
                                ),
                              );
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppColors.successGreen,
                                content: Text(
                                  appState.tr('تم إرسال الطلب', 'Order sent!'),
                                ),
                              ),
                            );
                          },
                    child: Text(
                      appState.tr('إرسال طلب الاستعارة', 'Submit Request'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
