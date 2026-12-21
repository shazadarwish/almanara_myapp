import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              appState.isLibrarian ? appState.tr('صاحب المكتبة', 'Librarian') : appState.tr('مستعير كتب', 'Borrower'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(appState.currentUserPhone, style: const TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 24),
            Card(
              color: Colors.white,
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
                    title: Text(appState.tr('تسجيل الخروج', 'Logout'), style: const TextStyle(color: Colors.red)),
                    onTap: () => appState.logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}