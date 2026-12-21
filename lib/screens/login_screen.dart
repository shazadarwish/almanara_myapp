import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController(text: '0933123456');
  bool _isRegisterMode = false;
  bool _asLibrarian = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    appState.tr('جامعة دمشق - 2026-2027', 'Damascus Univ - 2026-2027'),
                    style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
                  ),
                  TextButton.icon(
                    onPressed: () => appState.toggleLanguage(),
                    icon: const Icon(Icons.language, color: AppColors.primaryOrange, size: 18),
                    label: Text(
                      appState.isArabic ? 'English' : 'العربية',
                      style: const TextStyle(color: AppColors.primaryOrange, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: AppColors.lightOrange,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.menu_book_rounded, size: 50, color: AppColors.primaryOrange),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                appState.tr('المنارة', 'Al-Manara'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              Text(
                appState.tr('تطبيق استعارة الكتب', 'Book Borrowing App'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppColors.textGrey),
              ),
              const SizedBox(height: 36),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _asLibrarian = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_asLibrarian ? AppColors.primaryOrange : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            appState.tr('مستعير كتب', 'Borrower'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: !_asLibrarian ? Colors.white : AppColors.textGrey,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
 onTap: () => setState(() => _asLibrarian = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _asLibrarian ? AppColors.primaryOrange : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            appState.tr('صاحب المكتبة', 'Librarian'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _asLibrarian ? Colors.white : AppColors.textGrey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: '09XXXXXXXX',
                  prefixIcon: const Icon(Icons.phone_android, color: AppColors.primaryOrange),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  if (_phoneController.text.trim().isEmpty) return;
                  appState.login(_phoneController.text.trim(), _asLibrarian);
                },
                child: Text(
                  _isRegisterMode
                      ? appState.tr('إنشاء حساب جديد', 'Create Account')
                      : appState.tr('تسجيل الدخول', 'Sign In'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isRegisterMode = !_isRegisterMode),
                child: Text(
                  _isRegisterMode
                      ? appState.tr('لديك حساب بالفعل؟ تسجيل الدخول', 'Already have an account? Login')
                      : appState.tr('ليس لديك حساب؟ إنشاء حساب جديد', 'New user? Create an account'),
                  style: const TextStyle(color: AppColors.darkOrange, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}