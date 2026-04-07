import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/order.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../services/storage_service.dart';
import 'order_detail_screen.dart';

// Helper: thêm nhiều sản phẩm vào giỏ và chỉ lưu Firestore 1 lần
Future<bool> _reOrderItems(CartProvider cartProvider, Order order) async {
  bool allAdded = true;

  for (var item in order.items) {
    if (item.productId == null) {
      allAdded = false;
      continue;
    }
    final p = Product(
      id: item.productId!,
      name: item.productName,
      image: item.productImage,
      price: item.price,
      description: '',
      category: '',
      rating: 0,
      reviewCount: 0,
    );
    // Thêm vào bộ nhớ (không ghi Firestore từng bước)
    cartProvider.addItemLocal(CartItem(product: p), item.quantity);
  }

  // Lưu Firestore 1 lần duy nhất sau khi cập nhật xong
  await cartProvider.persistToFirestore();
  return allAdded;
}

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late Future<List<Order>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = StorageService.getOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử đơn hàng'),
        backgroundColor: Colors.pink,
      ),
      body: FutureBuilder<List<Order>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }
          
          final orderHistory = snapshot.data ?? [];

          if (orderHistory.isEmpty) {
            return const Center(child: Text('Chưa có đơn hàng nào'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orderHistory.length,
            itemBuilder: (context, index) {
              final order = orderHistory[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    ListTile(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(order: order)),
                        );
                      },
                      leading: const Icon(Icons.receipt_long, color: Colors.pink, size: 30),
                      title: Text('Đơn hàng ${order.orderId}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          'Ngày: ${order.date}\nTrạng thái: ${order.status}',
                          style: const TextStyle(fontSize: 12)),
                      trailing: Text(
                        '${order.total.toStringAsFixed(0)}đ',
                        style: const TextStyle(
                            color: Colors.pink, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${order.items.length} mặt hàng', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          TextButton.icon(
                            onPressed: () async {
                              final cartProvider = context.read<CartProvider>();
                              // Gom tất cả sản phẩm vào bộ nhớ, sau đó lưu Firestore 1 lần
                              final allAdded = await _reOrderItems(cartProvider, order);

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(allAdded
                                      ? 'Đã thêm toàn bộ sản phẩm vào giỏ hàng!'
                                      : 'Đã thêm sản phẩm (một số đơn cũ không hỗ trợ mua lại).'),
                                    action: SnackBarAction(
                                      label: 'XEM GIỎ',
                                      textColor: Colors.white,
                                      onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.replay, color: Colors.green),
                            label: const Text('Mua lại', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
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
    );
  }
}
