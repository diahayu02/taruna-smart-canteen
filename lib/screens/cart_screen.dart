
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/cart_service.dart';

class CartScreen extends StatefulWidget {
  final String studentName;

  const CartScreen({
    super.key,
    required this.studentName,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool isLoading = false;

  static const Color pink = Color(0xFFF8C9DC);
  static const Color purple = Color(0xFFDCCCF8);
  static const Color dark = Color(0xFF55465C);

  String formatRupiah(int value) {
    final text = value.toString();
    final result = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      result.write(text[i]);
      final remaining = text.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp $result';
  }

  Future<void> checkout() async {
    final cart = CartService.instance;

    if (cart.items.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu.'),
        ),
      );
      return;
    }

    final stallId = cart.stallId;
    final stallName = cart.stallName;

    if (stallId == null || stallId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stand pesanan tidak ditemukan.'),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final orderItems = cart.items.values.map((item) {
        return {
          'productId': item['productId'],
          'name': item['name'],
          'price': item['price'],
          'quantity': item['quantity'],
          'imageUrl': item['imageUrl'],
        };
      }).toList();

      await FirebaseFirestore.instance.collection('orders').add({
        'uid': user.uid,
        'studentName': widget.studentName,
        'stallId': stallId,
        'stallName': stallName ?? stallId,
        'items': orderItems,
        'totalPrice': cart.totalPrice,
        'status': 'menunggu',
        'createdAt': FieldValue.serverTimestamp(),
      });

      cart.clearCart();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 55,
          ),
          title: const Text('Pesanan Berhasil!'),
          content: Text(
            'Pesananmu dari ${stallName ?? 'stand kantin'} '
            'sudah tersimpan. Silakan tunggu informasi selanjutnya.',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checkout gagal: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      appBar: AppBar(
        title: const Text(
          'Keranjang Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
        backgroundColor: pink,
        foregroundColor: dark,
        elevation: 0,
      ),
      body: AnimatedBuilder(
        animation: CartService.instance,
        builder: (context, child) {
          final cart = CartService.instance;
          final items = cart.items.values.toList();

          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: purple,
                  ),
                  SizedBox(height: 15),
                  Text(
                    'Keranjang masih kosong',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Yuk, pilih menu favoritmu!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1E8FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storefront,
                      color: dark,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Pesanan dari ${cart.stallName ?? cart.stallId ?? '-'}',
                        style: const TextStyle(
                          color: dark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];

                    final id = item['productId'] as String;
                    final name = item['name'] as String;
                    final price = item['price'] as int;
                    final quantity = item['quantity'] as int;
                    final imageUrl =
                        (item['imageUrl'] ?? '').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 75,
                              height: 75,
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, error, stack) =>
                                          const Icon(
                                        Icons.fastfood,
                                        color: purple,
                                        size: 35,
                                      ),
                                    )
                                  : const ColoredBox(
                                      color: Color(0xFFFFF0F5),
                                      child: Icon(
                                        Icons.fastfood,
                                        color: purple,
                                        size: 35,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: dark,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  formatRupiah(price),
                                  style: const TextStyle(
                                    color: Color(0xFFE58AAE),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _quantityButton(
                                      icon: Icons.remove,
                                      onPressed: () =>
                                          cart.decreaseQuantity(id),
                                    ),
                                    Padding(
                                      padding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        '$quantity',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    _quantityButton(
                                      icon: Icons.add,
                                      onPressed: () =>
                                          cart.increaseQuantity(id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => cart.removeItem(id),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pembayaran',
                          style: TextStyle(
                            fontSize: 16,
                            color: dark,
                          ),
                        ),
                        Text(
                          formatRupiah(cart.totalPrice),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : checkout,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pink,
                          foregroundColor: dark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator()
                            : const Text(
                                'Checkout Sekarang',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: pink,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 17,
          color: dark,
        ),
      ),
    );
  }
}
