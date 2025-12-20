import 'package:flutter/material.dart';
import '../../services/NotificationService.dart';
import '../../models/Notification.dart';

class CitizenNotificationsScreen extends StatelessWidget {
  final String userId;
  final NotificationService _notifService = NotificationService();

  CitizenNotificationsScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mes notifications")),
      body: StreamBuilder<List<NotificationItem>>(
        stream: _notifService.getUserNotificationsStream(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Aucune notification"));
          }

          final notifications = snapshot.data!;

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Icon(
                    notif.lu ? Icons.notifications_none : Icons.notifications_active,
                    color: notif.type == "vol"
                        ? Colors.red
                        : notif.type == "detection"
                            ? Colors.orange
                            : Colors.blue,
                  ),
                  title: Text(
                    notif.title,
                    style: TextStyle(
                      fontWeight: notif.lu ? FontWeight.normal : FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(notif.message, style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(
                        "${notif.type.toUpperCase()} • ${notif.dateHeure}",
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.grey),
                    onPressed: () async {
                      await _notifService.deleteNotification(notif.id);
                    },
                  ),
                  onTap: () async {
                    await _notifService.markAsRead(notif.id);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
