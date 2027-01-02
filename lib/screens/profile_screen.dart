import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _borrowerSearchController =
      TextEditingController();
  bool _isRefreshing = false;
  bool _isLinkingTelegram = false;
  bool _hasShownTelegramReminder = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && appState.hasToken) {
        _refreshProfileData(showLoader: false);
      }
    });
  }

  @override
  void dispose() {
    _borrowerSearchController.dispose();
    super.dispose();
  }

  void _showTelegramReminderIfNeeded() {
    if (!mounted || _hasShownTelegramReminder) return;
    if (!appState.needsTelegramLinkReminder) return;

    _hasShownTelegramReminder = true;
    final bot = appState.telegramBotUsername;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(
          appState.tr(
            'نصيحة: اربط حسابك ببوت $bot من صفحة ملفك لتتمكن من استعادة كلمة السر عند نسيانها.',
            'Tip: Link your account to $bot from your profile to recover your password via OTP.',
          ),
        ),
        action: SnackBarAction(
          label: appState.tr('ربط الآن', 'Link'),
          onPressed: () => _handleLinkTelegram(context),
        ),
      ),
    );
  }

  Future<void> _refreshProfileData({bool showLoader = true}) async {
    if (!appState.hasToken) return;
    if (showLoader && mounted) {
      setState(() => _isRefreshing = true);
    }
    try {
      await Future.wait([
        appState.fetchMeApi(),
        appState.fetchTelegramBotInfoApi(),
        appState.fetchWalletApi(),
        if (appState.isLibrarian)
          appState.fetchBorrowersApi(search: _borrowerSearchController.text),
      ]);
      _showTelegramReminderIfNeeded();
    } finally {
      if (mounted && showLoader) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _handleLinkTelegram(BuildContext context) async {
    if (_isLinkingTelegram) return;
    setState(() => _isLinkingTelegram = true);

    try {
      final res = await appState.generateTelegramLinkTokenApi();
      if (!context.mounted) return;

      if (res.error != null || res.url == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.error ?? 'تعذر توليد الرابط')),
        );
        return;
      }

      final uri = Uri.tryParse(res.url!);
      bool launched = false;
      if (uri != null && await canLaunchUrl(uri)) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }

      if (!context.mounted) return;
      final bot = appState.telegramBotUsername;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 7),
          content: Text(
            launched
                ? appState.tr(
                    'تم فتح رابط الربط. اضغط Start أو أرسل /start داخل $bot لإتمام الربط.',
                    'Link opened. Tap Start or send /start in $bot to complete linking.',
                  )
                : appState.tr(
                    'تعذر فتح تيليغرام تلقائياً. الرابط: ${res.url}',
                    'Could not open Telegram automatically. Link: ${res.url}',
                  ),
          ),
        ),
      );

      if (launched && appState.hasToken) {
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          await _refreshProfileData(showLoader: false);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLinkingTelegram = false);
      }
    }
  }

  void _showLibrarianTopUpDialog(
    BuildContext context, {
    required int userId,
    required String borrowerName,
    required String borrowerPhone,
    required String currentBalanceText,
  }) {
    final amountController = TextEditingController(text: '50');
    final presetAmounts = [25, 50, 100, 200];
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(appState.tr('شحن رصيد مستعير', 'Top up Borrower Wallet')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$borrowerName ($borrowerPhone)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                appState.tr(
                  'الرصيد الحالي: $currentBalanceText',
                  'Current balance: $currentBalanceText',
                ),
                style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                enabled: !isSubmitting,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: appState.tr('المبلغ', 'Amount'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presetAmounts.map((amount) {
                  return ActionChip(
                    label: Text('$amount'),
                    onPressed: isSubmitting
                        ? null
                        : () => amountController.text = amount.toString(),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: Text(appState.tr('إلغاء', 'Cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final amount =
                          double.tryParse(amountController.text.trim()) ?? 0;
                      if (amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              appState.tr(
                                'أدخل مبلغاً صحيحاً أكبر من صفر',
                                'Enter a valid amount greater than zero',
                              ),
                            ),
                          ),
                        );
                        return;
                      }

                      final confirmed = await showDialog<bool>(
                        context: dialogContext,
                        builder: (confirmCtx) => AlertDialog(
                          title: Text(
                            appState.tr('تأكيد الشحن', 'Confirm Top-up'),
                          ),
                          content: Text(
                            appState.tr(
                              'هل أنت متأكد من شحن رصيد "$borrowerName" بمبلغ $amount؟',
                              'Confirm topping up "$borrowerName" with $amount?',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(confirmCtx, false),
                              child: Text(appState.tr('تراجع', 'Back')),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryOrange,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(confirmCtx, true),
                              child: Text(appState.tr('تأكيد', 'Confirm')),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      setDialogState(() => isSubmitting = true);
                      final error = await appState.topUpWalletApi(
                        userId,
                        amount,
                      );
                      if (!context.mounted) return;

                      if (error != null) {
                        setDialogState(() => isSubmitting = false);
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(error)));
                        return;
                      }

                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appState.tr(
                              'تم شحن رصيد $borrowerName بنجاح',
                              'Topped up $borrowerName successfully',
                            ),
                          ),
                        ),
                      );
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(appState.tr('تأكيد الشحن', 'Confirm')),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        amountController.dispose();
      });
    });
  }

  Future<void> _handleLogout(BuildContext context) async {
    _hasShownTelegramReminder = false;
    await appState.logoutApi();
    if (!context.mounted) return;

    if (appState.authError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(appState.authError!)));
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}/$month/$day';
  }

  String _formatBalance(dynamic raw) {
    final value = raw is num
        ? raw.toDouble()
        : double.tryParse((raw ?? '').toString()) ?? 0;
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final isBusy = appState.isAuthLoading || _isRefreshing;
        final roleTitle = appState.isLibrarian
            ? appState.tr('صاحب المكتبة', 'Librarian')
            : appState.tr('مستعير كتب', 'Borrower');
        final displayName = appState.currentUserName.isNotEmpty
            ? appState.currentUserName
            : roleTitle;
        final transactions = appState.walletTransactions;
        final balanceText = _formatBalance(appState.walletBalance);
        final isLinked = appState.isTelegramLinked;
        final botUsername = appState.telegramBotUsername;

        return Scaffold(
          appBar: AppBar(
            title: Text(appState.tr('الملف الشخصي', 'Profile')),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: isBusy ? null : () => _refreshProfileData(),
              ),
            ],
          ),
          body: RefreshIndicator(
            color: AppColors.primaryOrange,
            onRefresh: () => _refreshProfileData(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Center(
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: AppColors.lightOrange,
                    child: Icon(
                      Icons.person,
                      size: 46,
                      color: AppColors.primaryOrange,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  appState.currentUserPhone,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textGrey),
                ),
                const SizedBox(height: 20),

                // بطاقة ربط حساب تيليغرام (للمستخدم العادي)
                if (!appState.isLibrarian) ...[
                  Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isLinked
                                      ? Colors.green.withValues(alpha: 0.12)
                                      : AppColors.lightOrange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.send_rounded,
                                  color: isLinked
                                      ? Colors.green
                                      : AppColors.primaryOrange,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      appState.tr(
                                        'ربط حساب تيليغرام',
                                        'Link Telegram Account',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isLinked
                                          ? appState.tr(
                                              'الحالة: مربوط ($botUsername)',
                                              'Status: Linked ($botUsername)',
                                            )
                                          : appState.tr(
                                              'الحالة: غير مربوط',
                                              'Status: Not Linked',
                                            ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: isLinked
                                            ? Colors.green
                                            : AppColors.darkOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryOrange,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: (isBusy || _isLinkingTelegram)
                                    ? null
                                    : () => _handleLinkTelegram(context),
                                child: _isLinkingTelegram
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        appState.tr(
                                          isLinked ? 'إعادة الربط' : 'ربط',
                                          isLinked ? 'Relink' : 'Link',
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            appState.tr(
                              'بعد الضغط على ربط سيُفتح رابط خاص بالبوت $botUsername؛ اضغط Start داخل البوت لتفعيل استعادة كلمة السر عبر OTP.',
                              'Tapping Link opens a unique $botUsername URL; tap Start in the bot to enable OTP password recovery.',
                            ),
                            style: const TextStyle(
                              color: AppColors.textGrey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // بطاقة المحفظة الإلكترونية للمستعير (عرض فقط - الشحن عبر المدير)
                if (!appState.isLibrarian) ...[
                  Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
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
                                  balanceText,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  appState.tr(
                                    'يتم شحن الرصيد من قِبل المدير وتصلك تفاصيله في الإشعارات.',
                                    'Top-ups are handled by the librarian and appear in notifications.',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.textGrey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (transactions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Card(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: Text(
                                appState.tr(
                                  'سجل حركات المحفظة',
                                  'Wallet Transactions',
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const Divider(height: 1),
                            ...transactions.take(5).map((tx) {
                              final isCredit = tx.amount >= 0;
                              final sign = isCredit ? '+' : '-';
                              final absAmount = _formatBalance(tx.amount.abs());
                              return ListTile(
                                dense: true,
                                leading: Icon(
                                  isCredit
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: isCredit ? Colors.green : Colors.red,
                                ),
                                title: Text(tx.title),
                                subtitle: Text(_formatDate(tx.date)),
                                trailing: Text(
                                  '$sign$absAmount',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isCredit ? Colors.green : Colors.red,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],

                // إدارة وشحن محافظ المستعيرين للمدير
                if (appState.isLibrarian)
                  Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet,
                                color: AppColors.primaryOrange,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appState.tr(
                                    'شحن محافظ المستعيرين',
                                    'Borrowers Wallets',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _borrowerSearchController,
                            onSubmitted: (val) =>
                                appState.fetchBorrowersApi(search: val),
                            decoration: InputDecoration(
                              hintText: appState.tr(
                                'بحث بالاسم أو رقم الموبايل...',
                                'Search by name or phone...',
                              ),
                              prefixIcon: const Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (appState.borrowers.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                appState.tr(
                                  'لا يوجد مستعيرون معروضون حالياً.',
                                  'No borrowers loaded yet.',
                                ),
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                ),
                              ),
                            )
                          else
                            ...appState.borrowers.map((borrower) {
                              final userId = borrower.id;
                              final name = borrower.name;
                              final phone = borrower.phone;
                              final borrowerBalance = _formatBalance(
                                borrower.balance,
                              );
                              return Column(
                                children: [
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      name.isEmpty ? '#$userId' : name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      appState.tr(
                                        '$phone • الرصيد: $borrowerBalance',
                                        '$phone • Balance: $borrowerBalance',
                                      ),
                                    ),
                                    trailing: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            AppColors.primaryOrange,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: userId <= 0
                                          ? null
                                          : () => _showLibrarianTopUpDialog(
                                              context,
                                              userId: userId,
                                              borrowerName: name.isEmpty
                                                  ? '#$userId'
                                                  : name,
                                              borrowerPhone: phone,
                                              currentBalanceText:
                                                  borrowerBalance,
                                            ),
                                      child: Text(appState.tr('شحن', 'Top up')),
                                    ),
                                  ),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),
                Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        activeThumbColor: AppColors.primaryOrange,
                        title: Text(
                          appState.tr('اللغة العربية (RTL)', 'Arabic (RTL)'),
                        ),
                        value: appState.isArabic,
                        onChanged: isBusy
                            ? null
                            : (val) => appState.updateLanguageApi(val),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: isBusy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.red,
                                ),
                              )
                            : const Icon(Icons.logout, color: Colors.red),
                        title: Text(
                          appState.tr('تسجيل الخروج', 'Logout'),
                          style: const TextStyle(color: Colors.red),
                        ),
                        onTap: isBusy ? null : () => _handleLogout(context),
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
