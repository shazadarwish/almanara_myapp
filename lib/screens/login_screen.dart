import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'forget_password_flow_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController(
    text: '0933123456',
  );
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForgotPassword() async {
    final phone = _phoneController.text.trim();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgetPasswordFlowScreen(initialPhone: phone),
      ),
    );
  }

  Future<void> _submit() async {
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    if (phone.isEmpty) {
      _showError(
        appState.tr('يرجى إدخال رقم الهاتف', 'Please enter phone number'),
      );
      return;
    }

    if (password.isEmpty) {
      _showError(
        appState.tr('يرجى إدخال كلمة المرور', 'Please enter password'),
      );
      return;
    }

    if (!_isRegisterMode) {
      final ok = await appState.loginApi(
        phone: phone,
        password: password,
        fallbackLibrarian: false,
      );

      if (!mounted) return;
      if (!ok) {
        _showError(
          appState.authError ??
              appState.tr('فشل تسجيل الدخول', 'Sign in failed'),
        );
      }
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError(
        appState.tr('يرجى إدخال الاسم الكامل', 'Please enter your full name'),
      );
      return;
    }

    final ok = await appState.registerApi(
      name: name,
      phone: phone,
      password: password,
    );

    if (!mounted) return;
    if (!ok) {
      _showError(
        appState.authError ??
            appState.tr('فشل إنشاء الحساب', 'Registration failed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final isLoading = appState.isAuthLoading;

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
                      TextButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => appState.toggleLanguage(),
                        icon: const Icon(
                          Icons.language,
                          color: AppColors.primaryOrange,
                          size: 18,
                        ),
                        label: Text(
                          appState.isArabic ? 'English' : 'العربية',
                          style: const TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                          ),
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
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 50,
                        color: AppColors.primaryOrange,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    appState.tr('المنارة', 'Al-Manara'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    appState.tr('تطبيق استعارة الكتب', 'Book Borrowing App'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textGrey,
                    ),
                  ),
                  const SizedBox(height: 36),
                  if (_isRegisterMode) ...[
                    TextField(
                      controller: _nameController,
                      enabled: !isLoading,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: appState.tr('الاسم الكامل', 'Full Name'),
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppColors.primaryOrange,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    enabled: !isLoading,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: '09XXXXXXXX',
                      prefixIcon: const Icon(
                        Icons.phone_android,
                        color: AppColors.primaryOrange,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    enabled: !isLoading,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: appState.tr('كلمة المرور', 'Password'),
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: AppColors.primaryOrange,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.textGrey,
                        ),
                      ),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: isLoading ? null : _submit,
                    child: isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isRegisterMode
                                ? appState.tr(
                                    'إنشاء حساب جديد',
                                    'Create Account',
                                  )
                                : appState.tr('تسجيل الدخول', 'Sign In'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => setState(
                                () => _isRegisterMode = !_isRegisterMode,
                              ),
                        child: Text(
                          _isRegisterMode
                              ? appState.tr(
                                  'لديك حساب بالفعل؟ تسجيل الدخول',
                                  'Already have an account? Login',
                                )
                              : appState.tr(
                                  'إنشاء حساب جديد',
                                  'Create Account',
                                ),
                          style: const TextStyle(
                            color: AppColors.darkOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!_isRegisterMode) ...[
                        const Text(
                          '•',
                          style: TextStyle(color: AppColors.textGrey),
                        ),
                        TextButton(
                          onPressed: isLoading ? null : _openForgotPassword,
                          child: Text(
                            appState.tr('نسيان كلمة السر', 'Forgot Password'),
                            style: const TextStyle(
                              color: AppColors.primaryOrange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
