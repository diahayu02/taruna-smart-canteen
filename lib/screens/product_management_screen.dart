
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState
    extends State<ProductManagementScreen> {
  static const Color pink = Color(0xFFF8BBD0);
  static const Color purple = Color(0xFFD1C4E9);
  static const Color yellow = Color(0xFFFFF0B3);
  static const Color background = Color(0xFFFFF8FB);

  final CollectionReference<Map<String, dynamic>> products =
      FirebaseFirestore.instance.collection('products');

  final List<String> categories = [
    'Makanan',
    'Minuman',
    'Snack',
  ];

  String? stallId;
  String stallName = 'Stand Kantin';
  bool isLoadingSeller = true;
  String? sellerError;

  @override
  void initState() {
    super.initState();
    loadSellerInfo();
  }

  Future<void> loadSellerInfo() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Pengguna belum login.');
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDoc.data();
      final id = userData?['stallId']?.toString();

      if (id == null || id.isEmpty) {
        throw Exception(
          'Akun penjual belum memiliki stallId.',
        );
      }

      final stallDoc = await FirebaseFirestore.instance
          .collection('stalls')
          .doc(id)
          .get();

      if (!mounted) return;

      setState(() {
        stallId = id;
        stallName =
            (stallDoc.data()?['name'] ?? id).toString();
        isLoadingSeller = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sellerError = e.toString();
        isLoadingSeller = false;
      });
    }
  }

  String formatPrice(int price) {
    return price.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  void showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            error ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> showProductForm({
    String? productId,
    Map<String, dynamic>? productData,
  }) async {
    final currentStallId = stallId;

    if (currentStallId == null) {
      showMessage(
        'Identitas stand belum ditemukan.',
        error: true,
      );
      return;
    }

    final bool isEdit = productId != null;

    final nameController = TextEditingController(
      text: productData?['name']?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: productData?['price']?.toString() ?? '',
    );

    final imageController = TextEditingController(
      text: productData?['imageUrl']?.toString() ?? '',
    );

    String selectedCategory =
        categories.contains(productData?['category'])
            ? productData!['category'] as String
            : 'Makanan';

    bool isAvailable =
        productData?['isAvailable'] != false;

    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                isEdit ? 'Edit Produk' : 'Tambah Produk',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: purple.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Produk untuk: $stallName',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 13),

                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: 'Nama Produk',
                          prefixIcon:
                              const Icon(Icons.fastfood),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(13),
                          ),
                        ),
                      ),

                      const SizedBox(height: 13),

                      TextField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Harga Produk',
                          prefixText: 'Rp ',
                          prefixIcon:
                              const Icon(Icons.payments),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(13),
                          ),
                        ),
                      ),

                      const SizedBox(height: 13),

                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        decoration: InputDecoration(
                          labelText: 'Kategori',
                          prefixIcon:
                              const Icon(Icons.category),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(13),
                          ),
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedCategory = value;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 13),

                      TextField(
                        controller: imageController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'URL Foto Produk',
                          hintText: 'https://...',
                          prefixIcon:
                              const Icon(Icons.image),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(13),
                          ),
                        ),
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),

                      const SizedBox(height: 12),

                      if (imageController.text
                          .trim()
                          .isNotEmpty)
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(13),
                          child: SizedBox(
                            width: double.infinity,
                            height: 130,
                            child: Image.network(
                              imageController.text.trim(),
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Container(
                                  color: pink.withValues(
                                    alpha: 0.2,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'Foto tidak dapat dimuat',
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                      const SizedBox(height: 8),

                      CheckboxListTile(
                        value: isAvailable,
                        activeColor: Colors.pink,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Produk tersedia',
                          style: TextStyle(fontSize: 14),
                        ),
                        subtitle: const Text(
                          'Siswa dapat melihat dan memesan produk ini.',
                          style: TextStyle(fontSize: 11),
                        ),
                        onChanged: (value) {
                          setDialogState(() {
                            isAvailable = value ?? true;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.black87,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name =
                              nameController.text.trim();

                          final price = int.tryParse(
                            priceController.text.trim(),
                          );

                          final imageUrl =
                              imageController.text.trim();

                          if (name.isEmpty) {
                            showMessage(
                              'Nama produk wajib diisi.',
                              error: true,
                            );
                            return;
                          }

                          if (price == null || price <= 0) {
                            showMessage(
                              'Masukkan harga produk yang valid.',
                              error: true,
                            );
                            return;
                          }

                          if (imageUrl.isNotEmpty) {
                            final uri = Uri.tryParse(imageUrl);

                            if (uri == null ||
                                !uri.hasAuthority ||
                                (uri.scheme != 'https' &&
                                    uri.scheme != 'http')) {
                              showMessage(
                                'URL foto harus berupa alamat HTTP atau HTTPS.',
                                error: true,
                              );
                              return;
                            }
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final data =
                                <String, dynamic>{
                              'name': name,
                              'price': price,
                              'category': selectedCategory,
                              'imageUrl': imageUrl,
                              'isAvailable': isAvailable,
                              'stallId': currentStallId,
                              'updatedAt':
                                  FieldValue.serverTimestamp(),
                            };

                            if (isEdit) {
                              await products
                                  .doc(productId)
                                  .update(data);
                            } else {
                              data['createdAt'] =
                                  FieldValue.serverTimestamp();

                              await products.add(data);
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            showMessage(
                              isEdit
                                  ? 'Produk berhasil diperbarui.'
                                  : 'Produk berhasil ditambahkan.',
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            showMessage(
                              'Gagal menyimpan produk: $e',
                              error: true,
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(isEdit ? 'Simpan' : 'Tambah'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    priceController.dispose();
    imageController.dispose();
  }

  Future<void> deleteProduct(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk?'),
          content: const Text(
            'Produk ini akan dihapus dari daftar menu kantin.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await products.doc(productId).delete();
      showMessage('Produk berhasil dihapus.');
    } catch (e) {
      showMessage(
        'Gagal menghapus produk: $e',
        error: true,
      );
    }
  }

  Future<void> toggleAvailability(
    String productId,
    bool currentValue,
  ) async {
    try {
      await products.doc(productId).update({
        'isAvailable': !currentValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      showMessage(
        !currentValue
            ? 'Produk sekarang tersedia.'
            : 'Produk berhasil dinonaktifkan.',
      );
    } catch (e) {
      showMessage(
        'Gagal mengubah ketersediaan: $e',
        error: true,
      );
    }
  }

  Widget buildProductCard(
    String productId,
    Map<String, dynamic> data,
  ) {
    final name =
        data['name']?.toString() ?? 'Produk';

    final price =
        (data['price'] as num?)?.toInt() ?? 0;

    final category =
        data['category']?.toString() ?? 'Lainnya';

    final imageUrl =
        data['imageUrl']?.toString() ?? '';

    final isAvailable =
        data['isAvailable'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: purple),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withValues(alpha: 0.06),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Container(
              width: 85,
              height: 85,
              color: pink.withValues(alpha: 0.3),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (context, error, stackTrace) {
                        return const Icon(
                          Icons.fastfood,
                          size: 35,
                          color: Colors.pink,
                        );
                      },
                    )
                  : const Icon(
                      Icons.fastfood,
                      size: 35,
                      color: Colors.pink,
                    ),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  category,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Rp ${formatPrice(price)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.pink,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  isAvailable
                      ? 'Tersedia'
                      : 'Tidak tersedia',
                  style: TextStyle(
                    fontSize: 11,
                    color: isAvailable
                        ? Colors.green
                        : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit produk',
                onPressed: () {
                  showProductForm(
                    productId: productId,
                    productData: data,
                  );
                },
                icon: const Icon(
                  Icons.edit,
                  color: Colors.blue,
                ),
              ),

              IconButton(
                tooltip: 'Hapus produk',
                onPressed: () => deleteProduct(productId),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),

              IconButton(
                tooltip: 'Ubah ketersediaan',
                onPressed: () {
                  toggleAvailability(
                    productId,
                    isAvailable,
                  );
                },
                icon: Icon(
                  isAvailable
                      ? Icons.toggle_on
                      : Icons.toggle_off,
                  color: isAvailable
                      ? Colors.green
                      : Colors.grey,
                  size: 30,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: pink,
        title: const Text(
          'Manajemen Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),

      floatingActionButton: stallId == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: purple,
              foregroundColor: Colors.black87,
              onPressed: () => showProductForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Produk'),
            ),

      body: isLoadingSeller
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : sellerError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Gagal memuat akun penjual:\n$sellerError',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                  stream: products
                      .where(
                        'stallId',
                        isEqualTo: stallId,
                      )
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Gagal memuat produk:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final documents =
                        snapshot.data?.docs.toList() ?? [];

                    documents.sort((a, b) {
                      final nameA =
                          (a.data()['name'] ?? '')
                              .toString()
                              .toLowerCase();

                      final nameB =
                          (b.data()['name'] ?? '')
                              .toString()
                              .toLowerCase();

                      return nameA.compareTo(nameB);
                    });

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(
                        18,
                        18,
                        18,
                        90,
                      ),
                      children: [
                        const Text(
                          'Kelola Menu Kantin',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          'Tambah, edit, dan atur ketersediaan produk.',
                          style: TextStyle(
                            color: Colors.black54,
                          ),
                        ),

                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: yellow,
                            borderRadius:
                                BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.storefront,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      stallName,
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${documents.length} Produk Terdaftar',
                                      style: const TextStyle(
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        if (documents.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(35),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.fastfood_outlined,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text('Belum ada produk.'),
                                Text(
                                  'Tekan Tambah Produk untuk memulai.',
                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...documents.map((document) {
                            return buildProductCard(
                              document.id,
                              document.data(),
                            );
                          }),
                      ],
                    );
                  },
                ),
    );
  }
}
