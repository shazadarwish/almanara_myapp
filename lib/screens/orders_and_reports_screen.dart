import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';

class OrdersAndReportsScreen extends StatefulWidget {
  const OrdersAndReportsScreen({super.key});

  @override
  State<OrdersAndReportsScreen> createState() => _OrdersAndReportsScreenState();
}

class _OrdersAndReportsScreenState extends State<OrdersAndReportsScreen> {
  String _filter = 'الكل';

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final list = _filter == 'الكل'
            ? appState.orders
            : appState.orders.where((o) => o.status == _filter).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(appState.tr('الطلبات والتقارير', 'Orders & Reports')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      appState.tr('الطلبات', 'Orders'),
                      '${appState.orders.length}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      appState.tr('المدفوعة', 'Paid'),
                      '${appState.orders.where((o) => o.paymentStatus == 'مدفوع').length}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['الكل', 'قيد التحضير', 'تم الإرسال', 'مستلمة'].map(
                    (s) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(s),
                          selected: _filter == s,
                          selectedColor: AppColors.primaryOrange,
                          onSelected: (_) => setState(() => _filter = s),
                        ),
                      );
                    },
                  ).toList(),
                ),
              ),
              const SizedBox(height: 12),
              ...list.map(
                (order) => Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${order.id} - ${order.bookTitle}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${order.returnDate} • ${order.location}',
                          style: const TextStyle(
                            color: AppColors.textGrey,
                            fontSize: 12,
                          ),
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DropdownButton<String>(
                              value: order.status,
                              items: ['قيد التحضير', 'تم الإرسال', 'مستلمة']
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) async {
                                if (v == null) return;
                                String? error;
                                if (v == 'received') {
                                  error = await appState.receiveOrderApi(
                                    order.id,
                                  );
                                } else if (v == 'request-return') {
                                  // error = await appState.requestOrderReturnApi(order.id);
                                } else if (v == 'cancelled' &&
                                    appState.isLibrarian) {
                                  // error = await appState.cancelOrderApi(order.id);
                                } else if (v == 'returned' &&
                                    appState.isLibrarian &&
                                    order.items.isNotEmpty) {
                                  error = await appState.confirmItemReturnApi(
                                    order.items.first.id,
                                  );
                                }

                                if (!context.mounted || error == null) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text(error),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String val) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
          Text(
            val,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryOrange,
            ),
          ),
        ],
      ),
    );
  }
}
