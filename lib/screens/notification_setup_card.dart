
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../services/notification_service.dart';

class NotificationSetupCard extends StatefulWidget {
  const NotificationSetupCard({super.key});

  @override
  State<NotificationSetupCard> createState() =>
      _NotificationSetupCardState();
}

class _NotificationSetupCardState
    extends State<NotificationSetupCard> {
  bool isLoading = false;
  String message = 'Notifikasi belum diaktifkan.';
  String? token;

  @override
  void initState() {
    super.initState();

    FirebaseMessaging.onMessage.listen((RemoteMessage remoteMessage) {
      if (!mounted) return;

      final title =
          remoteMessage.notification?.title ?? 'Taruna Smart Canteen';

      final body =
          remoteMessage.notification?.body ??
          'Ada pembaruan pesanan.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title: $body'),
          duration: const Duration(seconds: 5),
        ),
      );
    });
  }

  Future<void> activateNotification() async {
    setState(() {
      isLoading = true;
      message = 'Mengaktifkan notifikasi...';
    });

    try {
      final result =
          await NotificationService.enableNotifications();

      if (!mounted) return;

      setState(() {
        token = result;
        message = 'Notifikasi berhasil diaktifkan!';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('FCM berhasil diaktifkan untuk Chrome.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Gagal mengaktifkan notifikasi: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.notifications_active,
                  color: Colors.pink,
                  size: 28,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notifikasi Taruna Smart Canteen',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(message),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    isLoading ? null : activateNotification,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.notifications),
                label: Text(
                  isLoading
                      ? 'Memproses...'
                      : 'Aktifkan Notifikasi',
                ),
              ),
            ),
            if (token != null) ...[
              const SizedBox(height: 12),
              const Text(
                'Token FCM browser:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SelectableText(
                token!,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
