import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../services/storage_service.dart';

class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];

  List<CartItem> get items => _items;

  int get count {
    int total = 0;
    for (var item in _items) {
      total += item.quantity;
    }
    return total;
  }

  double get total {
    double sum = 0;
    for (var item in _items) {
      sum += item.product.price * item.quantity;
    }
    return sum;
  }

  Future<void> loadFromFirestore() async {
    _items = await StorageService.getCartItems();
    notifyListeners();
  }

  Future<void> addItem(CartItem newItem) async {
    final index = _items.indexWhere((i) => i.product.id == newItem.product.id);
    if (index != -1) {
      _items[index].quantity++;
    } else {
      _items.add(newItem);
    }
    notifyListeners();
    await StorageService.saveCartItems(_items);
  }

  /// Thêm vào bộ nhớ KHÔNG ghi Firestore (dùng để gom nhiều item cùng lúc).
  void addItemLocal(CartItem newItem, int quantity) {
    final index = _items.indexWhere((i) => i.product.id == newItem.product.id);
    if (index != -1) {
      _items[index].quantity += quantity;
    } else {
      _items.add(CartItem(product: newItem.product, quantity: quantity));
    }
  }

  /// Ghi toàn bộ giỏ hàng hiện tại lên Firestore (1 lần duy nhất).
  Future<void> persistToFirestore() async {
    notifyListeners();
    await StorageService.saveCartItems(_items);
  }

  Future<void> removeItem(int productId) async {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
    await StorageService.saveCartItems(_items);
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    final index = _items.indexWhere((i) => i.product.id == productId);
    if (index != -1) {
      if (quantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index].quantity = quantity;
      }
    }
    notifyListeners();
    await StorageService.saveCartItems(_items);
  }

  Future<void> clear() async {
    _items = [];
    notifyListeners();
    await StorageService.saveCartItems(_items);
  }
}
