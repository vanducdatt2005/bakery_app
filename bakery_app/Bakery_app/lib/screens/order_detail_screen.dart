import 'package:flutter/material.dart';
import '../models/order.dart';

class OrderDetailScreen extends StatelessWidget {
  final Order order;

  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết đơn hàng'),
        backgroundColor: Colors.pink,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mã đơn: ${order.orderId}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Ngày đặt: ${order.date}'),
                  Text('Trạng thái: ${order.status}'),
                  Text('Thanh toán: ${order.paymentMethod}'),
                  Text('Người nhận: ${order.receiver}'),
                  Text('SĐT: ${order.phone}'),
                  Text('Địa chỉ: ${order.address}'),
                  Text(
                      'Ghi chú: ${order.note.isEmpty ? "Không có" : order.note}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...order.items.map(
            (item) => Card(
              child: ListTile(
                leading: Image.asset(item.productImage,
                    width: 55, height: 55, fit: BoxFit.cover),
                title: Text(item.productName),
                subtitle: Text(
                    '${item.price.toStringAsFixed(0)} VNĐ x ${item.quantity}'),
                trailing: Text(
                  '${item.totalPrice.toStringAsFixed(0)} VNĐ',
                  style: const TextStyle(
                      color: Colors.pink, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
