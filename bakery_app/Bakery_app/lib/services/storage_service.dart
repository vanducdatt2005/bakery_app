import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/cart_item.dart';
import '../models/order.dart';
import 'auth_service.dart';

class StorageService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> saveFavoriteIds(List<int> ids) async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return;

    await _db.collection('users').doc(email.toLowerCase()).update({
      'favorites': ids,
    });
  }

  static Future<List<int>> getFavoriteIds() async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return [];

    final doc = await _db.collection('users').doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final list = data['favorites'] as List<dynamic>? ?? <dynamic>[];
      return list.map((e) => e as int).toList();
    }
    return [];
  }

  static Future<void> saveCartItems(List<CartItem> items) async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return;

    final data = items.map((e) => e.toJson()).toList();
    await _db.collection('users').doc(email.toLowerCase()).update({
      'cart': data,
    });
  }

  static Future<List<CartItem>> getCartItems() async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return [];

    final doc = await _db.collection('users').doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final list = data['cart'] as List<dynamic>? ?? <dynamic>[];
      return list.map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  static Future<void> saveOrder(Order order) async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return;

    final orderData = order.toJson();
    orderData['ownerEmail'] = email.toLowerCase(); // Lưu thêm email người đặt

    await _db.collection('orders').doc(order.orderId).set(orderData);
  }

  static Future<List<Order>> getOrders() async {
    final email = await AuthService.getCurrentUserEmail();
    if (email == null || email.isEmpty) return [];

    final snap = await _db.collection('orders')
        .where('ownerEmail', isEqualTo: email.toLowerCase())
        .get();

    final list = snap.docs.map((doc) => Order.fromJson(doc.data())).toList();
    
    // Sắp xếp: Parse trực tiếp chuỗi date "d/M/yyyy H:mm" để đảm bảo cả đơn cũ đều đúng
    list.sort((a, b) {
      final dtA = _parseDate(a);
      final dtB = _parseDate(b);
      if (dtA != null && dtB != null) return dtB.compareTo(dtA);
      if (dtA != null) return -1;
      if (dtB != null) return 1;
      return 0;
    });

    return list;
  }

  static DateTime? _parseDate(Order order) {
    // Ưu tiên createdAt
    if (order.createdAt != null) return order.createdAt;
    // Dự phòng: parse chuỗi "d/M/yyyy H:mm"
    try {
      final parts = order.date.split(' ');
      if (parts.length >= 2) {
        final d = parts[0].split('/');
        final t = parts[1].split(':');
        if (d.length == 3 && t.length == 2) {
          return DateTime(
            int.parse(d[2]), int.parse(d[1]), int.parse(d[0]),
            int.parse(t[0]), int.parse(t[1]),
          );
        }
      }
    } catch (_) {}
    return null;
  }
}
