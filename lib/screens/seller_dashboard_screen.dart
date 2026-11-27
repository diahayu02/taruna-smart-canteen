
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'welcome_screen.dart';
import 'product_management_screen.dart';

class SellerDashboardScreen extends StatelessWidget {
  const SellerDashboardScreen({super.key});

  static const Color pink = Color(0xFFF8BBD0);
  static const Color purple = Color(0xFFD1C4E9);
  static const Color yellow = Color(0xFFFFF0B3);
  static const Color background = Color(0xFFFFF8FB);

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const WelcomeScreen(),
      ),
      (route) => false,
    );
  }

  Color statusColor(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diproses':
        return Colors.blue;
      case 'siap diambil':
        return Colors.green;
      case 'selesai':
        return Colors.grey;
      default:
        return Colors.black54;
    }
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');

      return '$day/$month/$year • $hour:$minute';
    }

    return 'Waktu belum tersedia';
  }

  String formatPrice(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  Future<void> updateStatus(
    BuildContext context,
    String orderId,
    String newStatus,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status pesanan diubah menjadi $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui pesanan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget buildSummaryCard(
    String title,
    int count,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, size: 25, color: Colors.black87),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildOrderCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    final status = (data['status'] ?? 'menunggu').toString();
    final studentName =
        (data['studentName'] ?? 'Siswa').toString();
    final totalPrice =
        (data['totalPrice'] as num?)?.toInt() ?? 0;

    final items = data['items'] is List
        ? data['items'] as List
        : [];

    String buttonText = '';
    String nextStatus = '';

    if (status == 'menunggu') {
      buttonText = 'Terima Pesanan';
      nextStatus = 'diproses';
    } else if (status == 'diproses') {
      buttonText = 'Tandai Siap Diambil';
      nextStatus = 'siap diambil';
    } else if (status == 'siap diambil') {
      buttonText = 'Selesaikan Pesanan';
      nextStatus = 'selesai';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: purple),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: pink,
                child: Icon(
                  Icons.receipt_long,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      formatDate(data['createdAt']),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor(status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor(status),
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 25),

          const Text(
            'Detail Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          ...items.map((item) {
            final product =
                Map<String, dynamic>.from(item as Map);

            final name =
                product['name']?.toString() ?? 'Produk';
            final quantity =
                (product['quantity'] as num?)?.toInt() ?? 0;
            final price =
                (product['price'] as num?)?.toInt() ?? 0;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text('$name x$quantity'),
                  ),
                  Text(
                    'Rp ${formatPrice(price * quantity)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }),

          const Divider(height: 25),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Rp ${formatPrice(totalPrice)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: Colors.pink,
                ),
              ),
            ],
          ),

          if (buttonText.isNotEmpty) ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  updateStatus(
                    context,
                    document.id,
                    nextStatus,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Pesanan telah selesai.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildSellerContent(
    BuildContext context,
    String stallId,
    String stallName,
  ) {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('stallId', isEqualTo: stallId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Gagal memuat pesanan:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final documents = snapshot.data?.docs ?? [];

        // Urutkan pesanan terbaru di bagian atas.
        documents.sort((a, b) {
          final dateA = a.data()['createdAt'];
          final dateB = b.data()['createdAt'];

          final timeA = dateA is Timestamp
              ? dateA.millisecondsSinceEpoch
              : 0;

          final timeB = dateB is Timestamp
              ? dateB.millisecondsSinceEpoch
              : 0;

          return timeB.compareTo(timeA);
        });

        final menunggu = documents.where(
          (doc) => doc.data()['status'] == 'menunggu',
        ).length;

        final diproses = documents.where(
          (doc) => doc.data()['status'] == 'diproses',
        ).length;

        final siapDiambil = documents.where(
          (doc) => doc.data()['status'] == 'siap diambil',
        ).length;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Dashboard Penjual',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              'Mengelola pesanan $stallName',
              style: const TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                buildSummaryCard(
                  'Menunggu',
                  menunggu,
                  yellow,
                  Icons.hourglass_empty,
                ),
                const SizedBox(width: 9),
                buildSummaryCard(
                  'Diproses',
                  diproses,
                  purple,
                  Icons.restaurant,
                ),
                const SizedBox(width: 9),
                buildSummaryCard(
                  'Siap Diambil',
                  siapDiambil,
                  pink,
                  Icons.check_circle_outline,
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Daftar Pesanan',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            if (documents.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.receipt_long,
                      size: 45,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text('Belum ada pesanan masuk.'),
                  ],
                ),
              )
            else
              ...documents.map(
                (document) => buildOrderCard(
                  context,
                  document,
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login kembali.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: pink,
        title: const Text(
          'Taruna Smart Canteen',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Manajemen Produk',
            icon: const Icon(
              Icons.inventory_2_rounded,
              color: Colors.black87,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ProductManagementScreen(),
                ),
              );
            },
          ),
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(
              Icons.logout,
              color: Colors.black87,
            ),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) {
            return Center(
              child: Text(
                'Gagal memuat akun penjual: ${userSnapshot.error}',
              ),
            );
          }

          if (userSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final userData = userSnapshot.data?.data();
          final stallId = userData?['stallId']?.toString();

          if (stallId == null || stallId.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Akun penjual belum memiliki stallId.\n'
                  'Periksa dokumen users pada Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('stalls')
                .doc(stallId)
                .snapshots(),
            builder: (context, stallSnapshot) {
              final stallData = stallSnapshot.data?.data();

              final stallName =
                  (stallData?['name'] ?? stallId).toString();

              return buildSellerContent(
                context,
                stallId,
                stallName,
              );
            },
          );
        },
      ),
    );
  }
}
