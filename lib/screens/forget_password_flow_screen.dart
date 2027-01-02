import 'dart:async';

import 'package:flutter/material.dart';

import '../state/app_state.dart';

class ForgetPasswordFlowScreen extends StatefulWidget {
  final String? initialPhone;
  const ForgetPasswordFlowScreen({super.key, this.initialPhone});

  @override
  State<ForgetPasswordFlowScreen> createState() =>
      _ForgetPasswordFlowScreenState();
}

class _ForgetPasswordFlowScreenState extends State<ForgetPasswordFlowScreen> {
  int _step = 0; // 0: phone, 1: otp, 2: new password
  bool _loading = false;
  String? _error;
  String? _resetToken;
  int _retrySeconds = 0;
  Timer? _timer;

  late final TextEditingController _phoneCtrl;
  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.initialPhone ?? '');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _retrySeconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_retrySeconds <= 1) {
        t.cancel();
        setState(() => _retrySeconds = 0);
      } else {
        setState(() => _retrySeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      setState(() => _error = 'يرجى إدخال رقم الهاتف');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await appState.sendForgotPasswordOtpApi(phone);
    if (!mounted) return;
    setState(() => _loading = false);

    if (res.retryAfterSeconds != null && res.retryAfterSeconds! > 0) {
      _startCooldown(res.retryAfterSeconds!);
    }
    if (res.error != null) {
      setState(() => _error = res.error);
      return;
    }
    setState(() => _step = 1);
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'رمز التحقق يجب أن يتكون من 6 خانات');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await appState.verifyForgotPasswordOtpApi(
      phone: _phoneCtrl.text.trim(),
      otp: otp,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (res.error != null || res.resetToken == null) {
      setState(() => _error = res.error ?? 'فشل التحقق من الرمز');
      return;
    }
    _resetToken = res.resetToken;
    setState(() => _step = 2);
  }

  Future<void> _resetPassword() async {
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    if (pass.length < 6) {
      setState(() => _error = 'كلمة المرور يجب ألا تقل عن 6 أحرف');
      return;
    }
    if (pass != confirm) {
      setState(() => _error = 'كلمة المرور وتأكيدها غير متطابقين');
      return;
    }
    if (_resetToken == null) {
      setState(() => _error = 'انتهت جلسة التحقق، أعد المحاولة');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await appState.resetPasswordWithTokenApi(
      phone: _phoneCtrl.text.trim(),
      resetToken: _resetToken!,
      password: pass,
      passwordConfirmation: confirm,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (err != null) {
      setState(() => _error = err);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['نسيان كلمة السر', 'رمز التحقق (OTP)', 'كلمة سر جديدة'];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_step])),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'يصل رمز التحقق (صالح لمدة 5 دقائق) على بوت @ttvh_bot فقط إذا كان الحساب مربوطاً مسبقاً من صفحة الملف الشخصي.',
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
            ],
            if (_step == 0) ...[
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: (_loading || _retrySeconds > 0) ? null : _sendOtp,
                child: Text(
                  _retrySeconds > 0
                      ? 'أعد المحاولة بعد $_retrySeconds ثانية'
                      : 'إرسال رمز التحقق',
                ),
              ),
            ] else if (_step == 1) ...[
              Text(
                'الرقم: ${_phoneCtrl.text.trim()}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'رمز التحقق (6 خانات)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loading ? null : _verifyOtp,
                child: const Text('تأكيد الرمز'),
              ),
              TextButton(
                onPressed: _retrySeconds > 0 ? null : _sendOtp,
                child: Text(
                  _retrySeconds > 0
                      ? 'إعادة الإرسال بعد $_retrySeconds ث'
                      : 'إعادة إرسال الرمز',
                ),
              ),
            ] else ...[
              TextField(
                controller: _passCtrl,
                obscureText: _obscurePass,
                decoration: InputDecoration(
                  labelText: 'كلمة السر الجديدة',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePass ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscurePass,
                decoration: const InputDecoration(
                  labelText: 'تأكيد كلمة السر',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading ? null : _resetPassword,
                child: const Text('حفظ كلمة السر الجديدة'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
