
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  static const String vapidKey =
      'BKGmnb9wt9OKuxgJ1v3_kipkQK7uIve6xzjW5RANQwvA7b29pHDY2qqCC6qVq3aUTmuDNriOeB95a25GECco620';

  static Future<String?> enableNotifications() async {
    if (!kIsWeb) {
      throw Exception('Fitur ini khusus Chrome.');
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final messaging = FirebaseMessaging.instance;

    // Periksa dukungan FCM browser.
    final supported = await messaging.isSupported();

    if (!supported) {
      throw Exception(
        'FCM tidak didukung pada browser atau konteks halaman ini. Gunakan Chrome melalui localhost.',
      );
    }

    // Minta izin notifikasi.
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus ==
        AuthorizationStatus.denied) {
      throw Exception(
        'Izin notifikasi ditolak. Ubah izin situs Chrome menjadi Allow.',
      );
    }

    // Ambil token dengan service worker yang sudah disiapkan.
    final token = await messaging.getToken(
      vapidKey: vapidKey,
      serviceWorkerScriptPath: 'firebase-messaging-sw.js',
    );

    if (token == null || token.isEmpty) {
      throw Exception('Token FCM gagal dibuat.');
    }

    // Simpan token ke Firestore.
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('fcmTokens')
        .doc(token)
        .set({
      'token': token,
      'platform': 'web',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return token;
  }
}
