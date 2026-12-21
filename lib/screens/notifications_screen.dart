import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appState.tr('الإشعارات', 'Notifications'))),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: appState.notifications.length,
        itemBuilder: (context, i) {
          final n = appState.notifications[i];
          return Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.notifications_active, color: AppColors.primaryOrange),
              title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(n.body),
              trailing: Text(n.time, style: const TextStyle(fontSize: 11, color: AppColors.textGrey)),
            ),
          );
        },
      ),
    );
  }
}