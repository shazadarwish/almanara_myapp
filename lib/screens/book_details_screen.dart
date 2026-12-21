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
final TextEditingController _locationController = TextEditingController(text: 'دمشق - البرامكة');
String _returnDate = '2027/01/15';
String _paymentMethod = 'الدفع عند الاستلام';
@override
Widget build(BuildContext context) {
final book = widget.book;
return Scaffold(
appBar: AppBar(
title: Text(appState.tr('تفاصيل الكتاب', 'Book Details')),
actions: [
IconButton(
icon: Icon(book.isFavorite ? Icons.favorite : Icons.favorite_border, color: AppColors.primaryOrange),
onPressed: () => setState(() => appState.toggleFavorite(book.id)),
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
decoration: BoxDecoration(color: AppColors.lightOrange, borderRadius: BorderRadius.circular(18)),
child: const Icon(Icons.menu_book_rounded, size: 70, color: AppColors.primaryOrange),
),
),
const SizedBox(height: 20),
Text(book.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
Text('${book.author} • ${book.category}', style: const TextStyle(color: AppColors.textGrey)),
const SizedBox(height: 12),
Text(book.description, style: const TextStyle(color: AppColors.textGrey, height: 1.5)),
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
_returnDate = '${picked.year}/${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}';
});
}
},
child: Container(
padding: const EdgeInsets.all(14),
decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text('${appState.tr('موعد الإرجاع:', 'Return Date:')} $_returnDate'),
const Icon(Icons.calendar_today, color: AppColors.primaryOrange),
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
prefixIcon: const Icon(Icons.location_on_outlined, color: AppColors.primaryOrange),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
),
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: RadioListTile<String>(
contentPadding: EdgeInsets.zero,
activeColor: AppColors.primaryOrange,
title: Text(appState.tr('عند الاستلام', 'Cash'), style: const TextStyle(fontSize: 13)),
value: 'الدفع عند الاستلام',
groupValue: _paymentMethod,
onChanged: (v) => setState(() => _paymentMethod = v!),
),
),
Expanded(
child: RadioListTile<String>(
contentPadding: EdgeInsets.zero,
activeColor: AppColors.primaryOrange,
title: Text(appState.tr('دفع إلكتروني', 'Online'), style: const TextStyle(fontSize: 13)),
value: 'دفع إلكتروني',
groupValue: _paymentMethod,
onChanged: (v) => setState(() => _paymentMethod = v!),
),
),
],
),
const SizedBox(height: 16),
SizedBox(
width: double.infinity,
child: ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: AppColors.primaryOrange,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(vertical: 16),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
),
onPressed: book.quantity <= 0
? null
: () {
appState.placeOrder(book, _returnDate, _locationController.text.trim(), _paymentMethod);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(backgroundColor: AppColors.successGreen, content: Text(appState.tr('تم إرسال الطلب!', 'Order sent!'))),
);
Navigator.pop(context);
},
child: Text(appState.
tr('إرسال طلب الاستعارة', 'Submit Request'), style: const TextStyle(fontWeight: FontWeight.bold)),
),
),
],
),
),
);
}
}