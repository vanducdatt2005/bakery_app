import 'package:cloud_firestore/cloud_firestore.dart';

class Discount {
  final String id;
  final String code;
  final String type; // 'percent' hoặc 'fixed'
  final double value;
  final double minOrder;
  final bool isActive;
  final String description;

  Discount({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    required this.minOrder,
    required this.isActive,
    required this.description,
  });

  factory Discount.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Discount(
      id: doc.id,
      code: data['code'] ?? '',
      type: data['type'] ?? 'percent',
      value: (data['value'] as num?)?.toDouble() ?? 0.0,
      minOrder: (data['minOrder'] as num?)?.toDouble() ?? 0.0,
      isActive: data['isActive'] ?? true,
      description: data['description'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'type': type,
      'value': value,
      'minOrder': minOrder,
      'isActive': isActive,
      'description': description,
    };
  }

  double apply(double total) {
    if (type == 'percent') {
      return total * (value / 100);
    } else {
      return value;
    }
  }

  String get displayDiscount {
    if (type == 'percent') {
      return 'Giảm ${value.toStringAsFixed(0)}%';
    } else {
      return 'Giảm ${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}đ';
    }
  }
}
