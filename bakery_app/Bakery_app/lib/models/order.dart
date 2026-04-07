class OrderItem {
  final String productName;
  final String productImage;
  final double price;
  final int quantity;
  final int? productId;

  OrderItem({
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    this.productId,
  });

  double get totalPrice => price * quantity;

  Map<String, dynamic> toJson() {
    return {
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'quantity': quantity,
      'productId': productId,
    };
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productName: json['productName'],
      productImage: json['productImage'],
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'],
      productId: json['productId'] as int?,
    );
  }
}

class Order {
  final String orderId;
  final String date;
  final double total;
  final String status;
  final String paymentMethod;
  final String receiver;
  final String phone;
  final String address;
  final String note;
  final List<OrderItem> items;
  final DateTime? createdAt;

  Order({
    required this.orderId,
    required this.date,
    required this.total,
    required this.status,
    required this.paymentMethod,
    required this.receiver,
    required this.phone,
    required this.address,
    required this.note,
    required this.items,
    this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'date': date,
      'total': total,
      'status': status,
      'paymentMethod': paymentMethod,
      'receiver': receiver,
      'phone': phone,
      'address': address,
      'note': note,
      'items': items.map((e) => e.toJson()).toList(),
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      orderId: json['orderId'],
      date: json['date'],
      total: (json['total'] as num).toDouble(),
      status: json['status'],
      paymentMethod: json['paymentMethod'],
      receiver: json['receiver'],
      phone: json['phone'],
      address: json['address'],
      note: json['note'],
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : null,
    );
  }
}
