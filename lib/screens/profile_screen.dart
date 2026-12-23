import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
const ProfileScreen({super.key});

void _showTopUpDialog(BuildContext context) {
final controller = TextEditingController(text: '2000');
final presetAmounts = [1000, 2000, 5000, 10000];

showDialog(
context: context,
builder: (ctx) => AlertDialog(
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
title: Text(appState.tr('شحن المحفظة الإلكترونية', 'Top up Wallet')),
content: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
TextField(
controller: controller,
keyboardType: TextInputType.number,
decoration: InputDecoration(
labelText: appState.tr('المبلغ (ل.س)', 'Amount (SYP)'),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
),
),
const SizedBox(height: 12),
Wrap(
spacing: 8,
runSpacing: 8,
children: presetAmounts.map((amount) {
return ActionChip(
label: Text('$amount ل.س'),
onPressed: () => controller.text = amount.toString(),
);
}).toList(),
),
],
),
actions: [
TextButton(
onPressed: () => Navigator.pop(ctx),
child: Text(appState.tr('إلغاء', 'Cancel')),
),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: AppColors.primaryOrange,
foregroundColor: Colors.white,
),
onPressed: () {
final amount = double.tryParse(controller.text.trim()) ?? 0;
if (amount > 0) {
appState.topUpWallet(amount);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(
appState.tr(
'تم شحن ${amount.toInt()} ل.س بنجاح',
'Topped up ${amount.toInt()} SYP',
),
),
),
);
}
Navigator.pop(ctx);
},
child: Text(appState.tr('تأكيد الشحن', 'Confirm')),
),
],
),
);
}

@override
Widget build(BuildContext context) {
return AnimatedBuilder(
animation: appState,
builder: (context, _) {
return Scaffold(
appBar: AppBar(title: Text(appState.tr('الملف الشخصي', 'Profile'))),
body: Padding(
padding: const EdgeInsets.all(20),
child: Column(
children: [
const CircleAvatar(
radius: 42,
backgroundColor: AppColors.lightOrange,
child: Icon(Icons.person, size: 46, color: AppColors.primaryOrange),
),
const SizedBox(height: 10),
Text(
appState.isLibrarian
? appState.tr('صاحب المكتبة', 'Librarian')
    : appState.tr('مستعير كتب', 'Borrower'),
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
Text(
appState.currentUserPhone,
style: const TextStyle(color: AppColors.textGrey),
),
const SizedBox(height: 20),

// بطاقة المحفظة الإلكترونية (تظهر للمستعير أو للجميع حسب الحاجة)
if (!appState.isLibrarian)
Card(
color: Colors.white,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
child: Padding(
padding: const EdgeInsets.all(16),
child: Row(
children: [
Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: AppColors.lightOrange,
borderRadius: BorderRadius.circular(12),
),
child: const Icon(
Icons.account_balance_wallet,
color: AppColors.primaryOrange,
size: 28,
),
),
const SizedBox(width: 12),
Expanded(
 child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
appState.tr('رصيد المحفظة', 'Wallet Balance'),
style: const TextStyle(
color: AppColors.textGrey,
fontSize: 13,
),
),
const SizedBox(height: 2),
Text(
'${appState.walletBalance.toInt()} ${appState.tr('ل.س', 'SYP')}',
style: const TextStyle(
fontSize: 20,
fontWeight: FontWeight.bold,
),
),
],
),
),
ElevatedButton.icon(
style: ElevatedButton.styleFrom(
backgroundColor: AppColors.primaryOrange,
foregroundColor: Colors.white,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(10),
),
),
onPressed: () => _showTopUpDialog(context),
icon: const Icon(Icons.add, size: 18),
label: Text(appState.tr('شحن', 'Top up')),
),
],
),
),
),

const SizedBox(height: 16),
Card(
color: Colors.white,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
child: Column(
children: [
SwitchListTile(
activeColor: AppColors.primaryOrange,
title: Text(appState.tr('اللغة العربية (RTL)', 'Arabic (RTL)')),
value: appState.isArabic,
onChanged: (_) => appState.toggleLanguage(),
),
const Divider(height: 1),
ListTile(
leading: const Icon(Icons.logout, color: Colors.red),
title: Text(
appState.tr('تسجيل الخروج', 'Logout'),
style: const TextStyle(color: Colors.red),
),
onTap: () => appState.logout(),
),
],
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