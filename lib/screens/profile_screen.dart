import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && appState.hasToken) {
        appState.fetchMeApi();
      }
    });
  }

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
                  label: Text('$amount ${appState.tr('ل.س', 'SYP')}'),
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
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    });
  }

  Future<void> _handleLogout(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final isBusy = appState.isAuthLoading;
        final roleTitle = appState.isLibrarian
            ? appState.tr('صاحب المكتبة', 'Librarian')
            : appState.tr('مستعير كتب', 'Borrower');
        final displayName = appState.currentUserName.isNotEmpty
            ? appState.currentUserName
            : roleTitle;
        final transactions = appState.walletTransactions;

        return Scaffold(
          appBar: AppBar(title: Text(appState.tr('الملف الشخصي', 'Profile'))),
          body: ListView(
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

              // بطاقة المحفظة الإلكترونية
              if (!appState.isLibrarian)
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
                          onPressed: isBusy
                              ? null
                              : () => _showTopUpDialog(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(appState.tr('شحن', 'Top up')),
                        ),
                      ],
                    ),
                  ),
                ),

              // سجل حركات المحفظة
              if (!appState.isLibrarian && transactions.isNotEmpty) ...[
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
                          final absAmount = tx.amount.abs().toInt();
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
                              '$sign$absAmount ${appState.tr('ل.س', 'SYP')}',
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
                        isBusy
                            ? appState.tr(
                                'جاري تسجيل الخروج...',
                                'Logging out...',
                              )
                            : appState.tr('تسجيل الخروج', 'Logout'),
                        style: const TextStyle(color: Colors.red),
                      ),
                      onTap: isBusy ? null : () => _handleLogout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
