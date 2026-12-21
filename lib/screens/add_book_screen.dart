import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key});

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<AddBookScreen> {
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '5');
  final _priceCtrl = TextEditingController(text: '1500');
  final _descCtrl = TextEditingController();
  String _category = 'برمجة وحاسوب';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appState.tr('إضافة كتاب جديد', 'Add Book'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _field(_titleCtrl, appState.tr('اسم الكتاب', 'Title')),
            _field(_authorCtrl, appState.tr('المؤلف', 'Author')),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              items: appState.categories.where((c) => c != 'الكل').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _field(_qtyCtrl, appState.tr('الكمية', 'Qty'), isNum: true)),
                const SizedBox(width: 12),
                Expanded(child: _field(_priceCtrl, appState.tr('السعر', 'Price'), isNum: true)),
              ],
            ),
            _field(_descCtrl, appState.tr('الوصف', 'Description'), maxLines: 3),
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
                onPressed: () {
                  if (_titleCtrl.text.trim().isEmpty) return;
                  appState.addBook(
                    Book(
                      id: 'b${DateTime.now().millisecondsSinceEpoch}',
                      title: _titleCtrl.text.trim(),
                      author: _authorCtrl.text.trim().isEmpty ? 'غير محدد' : _authorCtrl.text.trim(),
                      category: _category,
                      quantity: int.tryParse(_qtyCtrl.text) ?? 1,
                      price: double.tryParse(_priceCtrl.text) ?? 1000,
                      description: _descCtrl.text.trim(),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: Text(appState.tr('حفظ الكتاب', 'Save Book'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {bool isNum = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: maxLines,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}