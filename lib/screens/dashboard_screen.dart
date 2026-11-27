
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/cart_service.dart';
import 'cart_screen.dart';
import 'welcome_screen.dart';
import 'order_history_screen.dart';
import 'seller_dashboard_screen.dart';
import 'notification_setup_card.dart';

class DashboardScreen extends StatefulWidget {
  final String role;

  const DashboardScreen({
    super.key,
    required this.role,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? selectedStallId;
  String selectedCategory = 'Semua';
  String searchQuery = '';

  final TextEditingController searchController =
      TextEditingController();

  static const Color pink = Color(0xFFF8C9DC);
  static const Color purple = Color(0xFFDCCCF8);
  static const Color yellow = Color(0xFFFFE9A8);
  static const Color dark = Color(0xFF55465C);

  final List<String> categories = [
    'Semua',
    'Makanan',
    'Minuman',
    'Snack',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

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

  Future<void> changeStall(
    String newStallId,
    String newStallName,
  ) async {
    final cart = CartService.instance;

    if (selectedStallId == newStallId) return;

    if (cart.items.isNotEmpty && cart.stallId != newStallId) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Ganti Stand?'),
            content: Text(
              'Keranjangmu berisi produk dari '
              '${cart.stallName ?? 'stand sebelumnya'}. '
              'Jika berpindah stand, keranjang akan dikosongkan. '
              'Lanjutkan?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Ya, Ganti'),
              ),
            ],
          );
        },
      );

      if (confirm != true || !mounted) return;

      cart.clearCart();
    }

    if (!mounted) return;

    setState(() {
      selectedStallId = newStallId;
      selectedCategory = 'Semua';
      searchQuery = '';
      searchController.clear();
    });
  }

  Future<void> addProductToCart({
    required String productId,
    required String name,
    required int price,
    required String imageUrl,
    required String stallId,
    required String stallName,
  }) async {
    final success = CartService.instance.addItem(
      id: productId,
      name: name,
      price: price,
      imageUrl: imageUrl,
      stallId: stallId,
      stallName: stallName,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name ditambahkan ke keranjang'),
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Keranjang masih berisi pesanan dari '
            '${CartService.instance.stallName}. '
            'Kosongkan keranjang untuk memilih stand lain.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == 'penjual') {
      return const SellerDashboardScreen();
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login kembali.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      appBar: AppBar(
        backgroundColor: pink,
        foregroundColor: dark,
        elevation: 0,
        title: const Text(
          'Taruna Smart Canteen',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          AnimatedBuilder(
            animation: CartService.instance,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.shopping_cart_outlined,
                    ),
                    onPressed: () async {
                      final userDoc =
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .get();

                      if (!context.mounted) return;

                      final name =
                          userDoc.data()?['name'] ?? 'Siswa';

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CartScreen(
                            studentName: name.toString(),
                          ),
                        ),
                      );
                    },
                  ),
                  if (CartService.instance.totalItems > 0)
                    Positioned(
                      right: 5,
                      top: 5,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${CartService.instance.totalItems}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Riwayat Pesanan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OrderHistoryScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              CartService.instance.clearCart();

              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const WelcomeScreen(),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          final studentName =
              userSnapshot.data?.data()?['name'] ?? 'Siswa';

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('stalls')
                .where('isActive', isEqualTo: true)
                .snapshots(),
            builder: (context, stallSnapshot) {
              if (stallSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Gagal memuat stand: ${stallSnapshot.error}',
                  ),
                );
              }

              if (stallSnapshot.connectionState ==
                      ConnectionState.waiting &&
                  !stallSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final stalls = stallSnapshot.data?.docs ?? [];

              if (stalls.isEmpty) {
                return const Center(
                  child: Text(
                    'Belum ada stand kantin yang tersedia.',
                  ),
                );
              }

              final currentStallExists = stalls.any(
                (stall) => stall.id == selectedStallId,
              );

              final activeStallId = currentStallExists
                  ? selectedStallId!
                  : stalls.first.id;

              final activeStall = stalls.firstWhere(
                (stall) => stall.id == activeStallId,
              );

              final activeStallName =
                  (activeStall.data()['name'] ?? 'Stand Kantin')
                      .toString();

              if (selectedStallId != activeStallId) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      selectedStallId = activeStallId;
                    });
                  }
                });
              }

              return Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          'Halo, $studentName! 👋',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'Mau jajan apa hari ini?',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 16),

                        const NotificationSetupCard(),

                        const SizedBox(height: 16),

                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFF8C9DC),
                                Color(0xFFDCCCF8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Taruna Smart Canteen',
                                      style: TextStyle(
                                        color: dark,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Pesan makanan dari kelas, '
                                      'ambil saat istirahat!',
                                      style: TextStyle(
                                        color: dark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.fastfood,
                                size: 55,
                                color: dark,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Pilih Stand Kantin',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          height: 105,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: stalls.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final stall = stalls[index];
                              final data = stall.data();

                              final stallName =
                                  (data['name'] ?? 'Stand Kantin')
                                      .toString();

                              final isSelected =
                                  stall.id == activeStallId;

                              return GestureDetector(
                                onTap: () {
                                  changeStall(
                                    stall.id,
                                    stallName,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(
                                    milliseconds: 200,
                                  ),
                                  width: 145,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? pink
                                        : Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFFE58AAE)
                                          : Colors.grey.shade200,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.storefront,
                                        size: 29,
                                        color: isSelected
                                            ? dark
                                            : purple,
                                      ),
                                      const SizedBox(height: 7),
                                      Text(
                                        stallName,
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: dark,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (isSelected)
                                        const Text(
                                          'Dipilih',
                                          style: TextStyle(
                                            color: dark,
                                            fontSize: 10,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 22),

                        Text(
                          'Menu $activeStallName',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: dark,
                          ),
                        ),

                        const SizedBox(height: 12),

                        TextField(
                          controller: searchController,
                          onChanged: (value) {
                            setState(() {
                              searchQuery = value.toLowerCase();
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Cari makanan atau minuman...',
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          height: 42,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              final selected =
                                  selectedCategory == category;

                              return ChoiceChip(
                                label: Text(category),
                                selected: selected,
                                selectedColor: pink,
                                backgroundColor: Colors.white,
                                labelStyle: TextStyle(
                                  color: dark,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    selectedCategory = category;
                                  });
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 16),

                        StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('products')
                              .where(
                                'stallId',
                                isEqualTo: activeStallId,
                              )
                              .snapshots(),
                          builder: (context, productSnapshot) {
                            if (productSnapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Gagal memuat menu: '
                                  '${productSnapshot.error}',
                                ),
                              );
                            }

                            if (productSnapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !productSnapshot.hasData) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(25),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final products =
                                productSnapshot.data?.docs ?? [];

                            final filteredProducts =
                                products.where((product) {
                              final data = product.data();

                              final available =
                                  data['isAvailable'] == true;

                              final name =
                                  (data['name'] ?? '')
                                      .toString()
                                      .toLowerCase();

                              final category =
                                  (data['category'] ?? '')
                                      .toString();

                              final matchesSearch =
                                  name.contains(searchQuery);

                              final matchesCategory =
                                  selectedCategory == 'Semua' ||
                                  category == selectedCategory;

                              return available &&
                                  matchesSearch &&
                                  matchesCategory;
                            }).toList();

                            if (filteredProducts.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(30),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.fastfood_outlined,
                                        size: 50,
                                        color: purple,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Menu belum tersedia.',
                                        style: TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return GridView.builder(
                              shrinkWrap: true,
                              physics:
                                  const NeverScrollableScrollPhysics(),
                              itemCount: filteredProducts.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.68,
                              ),
                              itemBuilder: (context, index) {
                                final product =
                                    filteredProducts[index];

                                final data = product.data();

                                final name =
                                    (data['name'] ?? 'Produk')
                                        .toString();

                                final price =
                                    (data['price'] as num?)
                                            ?.toInt() ??
                                        0;

                                final imageUrl =
                                    (data['imageUrl'] ?? '')
                                        .toString();

                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                        BorderRadius.circular(17),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: imageUrl.isNotEmpty
                                              ? Image.network(
                                                  imageUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (_, error, stack) {
                                                    return const ColoredBox(
                                                      color: Color(
                                                        0xFFFFF0F5,
                                                      ),
                                                      child: Center(
                                                        child: Icon(
                                                          Icons.fastfood,
                                                          size: 45,
                                                          color: purple,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                )
                                              : const ColoredBox(
                                                  color: Color(
                                                    0xFFFFF0F5,
                                                  ),
                                                  child: Center(
                                                    child: Icon(
                                                      Icons.fastfood,
                                                      size: 45,
                                                      color: purple,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                      ),

                                      Padding(
                                        padding:
                                            const EdgeInsets.fromLTRB(
                                          10,
                                          9,
                                          10,
                                          10,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              maxLines: 2,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight:
                                                    FontWeight.bold,
                                                color: dark,
                                              ),
                                            ),

                                            const SizedBox(height: 5),

                                            Text(
                                              formatRupiah(price),
                                              style: const TextStyle(
                                                color: Color(0xFFE58AAE),
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            ),

                                            const SizedBox(height: 8),

                                            SizedBox(
                                              width: double.infinity,
                                              height: 36,
                                              child: ElevatedButton.icon(
                                                onPressed: () {
                                                  addProductToCart(
                                                    productId: product.id,
                                                    name: name,
                                                    price: price,
                                                    imageUrl: imageUrl,
                                                    stallId:
                                                        activeStallId,
                                                    stallName:
                                                        activeStallName,
                                                  );
                                                },
                                                icon: const Icon(
                                                  Icons.add_shopping_cart,
                                                  size: 15,
                                                ),
                                                label: const Text(
                                                  'Tambah',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                style: ElevatedButton
                                                    .styleFrom(
                                                  backgroundColor:
                                                      pink,
                                                  foregroundColor:
                                                      dark,
                                                  elevation: 0,
                                                  padding:
                                                      EdgeInsets.zero,
                                                  shape:
                                                      RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius
                                                            .circular(10),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
