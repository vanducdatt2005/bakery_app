import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/discount.dart';
import '../data/mock_data.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── PRODUCTS ────────────────────────────────────────────

  Stream<List<Product>> getProducts() {
    return _db.collection('products').snapshots().map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        return Product(
          id: d['id'] ?? 0,
          name: d['name'] ?? '',
          image: d['image'] ?? '',
          price: (d['price'] as num?)?.toDouble() ?? 0.0,
          description: d['description'] ?? '',
          category: d['category'] ?? '',
          rating: (d['rating'] as num?)?.toDouble() ?? 0.0,
          reviewCount: d['reviewCount'] ?? 0,
        );
      }).toList();
    });
  }

  Future<void> addProduct(Product product) async {
    final id = DateTime.now().millisecondsSinceEpoch;
    await _db.collection('products').doc(id.toString()).set({
      'id': id,
      'name': product.name,
      'image': product.image,
      'price': product.price,
      'description': product.description,
      'category': product.category,
      'rating': product.rating,
      'reviewCount': product.reviewCount,
    });
  }

  Future<void> updateProduct(String docId, Product product) async {
    await _db.collection('products').doc(docId).update({
      'name': product.name,
      'image': product.image,
      'price': product.price,
      'description': product.description,
      'category': product.category,
      'rating': product.rating,
      'reviewCount': product.reviewCount,
    });
  }

  Future<void> deleteProduct(String docId) async {
    await _db.collection('products').doc(docId).delete();
  }

  Stream<List<Map<String, dynamic>>> getProductsWithId() {
    return _db.collection('products').snapshots().map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        data['docId'] = doc.id; // Lưu riêng docId thành chuỗi string
        return data;
      }).toList();
    });
  }

  // ─── DISCOUNTS ───────────────────────────────────────────

  Stream<List<Discount>> getDiscounts() {
    return _db.collection('discounts').snapshots().map((snap) {
      return snap.docs.map((doc) => Discount.fromFirestore(doc)).toList();
    });
  }

  Future<List<Discount>> getDiscountsOnce() async {
    final snap = await _db.collection('discounts').get();
    return snap.docs.map((doc) => Discount.fromFirestore(doc)).toList();
  }

  Future<void> addDiscount(Discount discount) async {
    await _db.collection('discounts').add(discount.toFirestore());
  }

  Future<void> updateDiscount(String id, Discount discount) async {
    await _db.collection('discounts').doc(id).update(discount.toFirestore());
  }

  Future<void> deleteDiscount(String id) async {
    await _db.collection('discounts').doc(id).delete();
  }

  Future<void> toggleDiscount(String id, bool isActive) async {
    await _db.collection('discounts').doc(id).update({'isActive': isActive});
  }

  // ─── SETTINGS ─────────────────────────────────────────────

  Stream<Map<String, dynamic>> getBannerSettings() {
    return _db.collection('app_settings').doc('banner').snapshots().map((snap) {
      if (snap.exists) {
        return snap.data() ?? {};
      }
      return {
        'isVisible': false,
        'title': 'Khuyến mãi cuối tuần',
        'subtitle': 'Giảm 20% cho đơn từ 200.000 VNĐ'
      };
    });
  }

  Future<void> updateBannerSettings(
      bool isVisible, String title, String subtitle) async {
    await _db.collection('app_settings').doc('banner').set({
      'isVisible': isVisible,
      'title': title,
      'subtitle': subtitle,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ─── SEED ────────────────────────────────────────────────

  Future<void> uploadMockData() async {
    final batch = _db.batch();
    for (final product in sweetProducts) {
      final ref = _db.collection('products').doc(product.id.toString());
      batch.set(ref, {
        'id': product.id,
        'name': product.name,
        'image': product.image,
        'price': product.price,
        'description': product.description,
        'category': product.category,
        'rating': product.rating,
        'reviewCount': product.reviewCount,
      });
    }
    await batch.commit();
  }
}
