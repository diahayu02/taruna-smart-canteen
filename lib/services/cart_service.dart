
import 'package:flutter/foundation.dart';

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final Map<String, Map<String, dynamic>> _items = {};

  String? _stallId;
  String? _stallName;

  Map<String, Map<String, dynamic>> get items => _items;

  String? get stallId => _stallId;
  String? get stallName => _stallName;

  int get totalItems {
    return _items.values.fold(
      0,
      (total, item) =>
          total + ((item['quantity'] as int?) ?? 0),
    );
  }

  int get totalPrice {
    return _items.values.fold(
      0,
      (total, item) =>
          total +
          ((item['price'] as int?) ?? 0) *
              ((item['quantity'] as int?) ?? 0),
    );
  }

  bool addItem({
    required String id,
    required String name,
    required int price,
    required String imageUrl,
    required String stallId,
    required String stallName,
  }) {
    if (_items.isNotEmpty && _stallId != stallId) {
      return false;
    }

    _stallId = stallId;
    _stallName = stallName;

    if (_items.containsKey(id)) {
      _items[id]!['quantity'] =
          ((_items[id]!['quantity'] as int?) ?? 0) + 1;
    } else {
      _items[id] = {
        'productId': id,
        'name': name,
        'price': price,
        'imageUrl': imageUrl,
        'quantity': 1,
        'stallId': stallId,
        'stallName': stallName,
      };
    }

    notifyListeners();
    return true;
  }

  void increaseQuantity(String id) {
    if (!_items.containsKey(id)) return;

    _items[id]!['quantity'] =
        ((_items[id]!['quantity'] as int?) ?? 0) + 1;

    notifyListeners();
  }

  void decreaseQuantity(String id) {
    if (!_items.containsKey(id)) return;

    final quantity = (_items[id]!['quantity'] as int?) ?? 0;

    if (quantity <= 1) {
      _items.remove(id);
    } else {
      _items[id]!['quantity'] = quantity - 1;
    }

    _resetStandIfEmpty();
    notifyListeners();
  }

  void removeItem(String id) {
    _items.remove(id);
    _resetStandIfEmpty();
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _stallId = null;
    _stallName = null;
    notifyListeners();
  }

  void _resetStandIfEmpty() {
    if (_items.isEmpty) {
      _stallId = null;
      _stallName = null;
    }
  }
}
