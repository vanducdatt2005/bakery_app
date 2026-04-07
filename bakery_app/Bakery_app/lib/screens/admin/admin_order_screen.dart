import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/order.dart' as app_model;

class AdminOrderScreen extends StatelessWidget {
  const AdminOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Đã xảy ra lỗi tải dữ liệu'));
        }

        final docs = (snapshot.data?.docs ?? []).toList();

        if (docs.isEmpty) {
          return const Center(child: Text('Chưa có đơn hàng nào trong hệ thống.'));
        }

        // Sắp xếp theo thời gian thực: mới nhất đứng đầu
        docs.sort((a, b) {
          final dataA = a.data() as Map<String, dynamic>;
          final dataB = b.data() as Map<String, dynamic>;

          DateTime? dtA = _parseOrderDate(dataA);
          DateTime? dtB = _parseOrderDate(dataB);

          if (dtA != null && dtB != null) return dtB.compareTo(dtA);
          if (dtA != null) return -1;
          if (dtB != null) return 1;
          return 0;
        });

        // Tính thống kê
        final totalOrders = docs.length;
        double totalRevenue = 0;
        int completedOrders = 0;

        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final total = (data['total'] as num).toDouble();
          final status = data['status'] as String? ?? '';
          
          totalRevenue += total;
          if (status == 'Đã giao hàng') {
            completedOrders++;
          }
        }

        return Column(
          children: [
            // Stats Header
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.teal.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Tổng Đơn', totalOrders.toString(), Icons.receipt_long, Colors.teal),
                  _buildStatItem('Doanh Thu', '${(totalRevenue / 1000).toStringAsFixed(0)}k', Icons.attach_money, Colors.green),
                  _buildStatItem('Hoàn Thành', completedOrders.toString(), Icons.check_circle, Colors.blue),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final order = app_model.Order.fromJson(data);
                  final email = data['ownerEmail'] ?? 'Khách viếng thăm';

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: order.status == 'Đã giao hàng' ? Colors.green : Colors.orange,
                        child: Icon(
                          order.status == 'Đã giao hàng' ? Icons.check : Icons.local_shipping,
                          color: Colors.white,
                        ),
                      ),
                      title: Text('Đơn ${order.orderId} - ${order.total.toStringAsFixed(0)}đ', 
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('$email\n${order.date}'),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Người nhận: ${order.receiver} - ${order.phone}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text('Địa chỉ: ${order.address}'),
                              Text('Thanh toán: ${order.paymentMethod}'),
                                Text('Trạng thái: ${order.status}', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                DropdownButton<String>(
                                  value: ['Đã đặt hàng', 'Đang giao', 'Đã giao hàng', 'Đã hủy'].contains(order.status) ? order.status : 'Đã đặt hàng',
                                  items: ['Đã đặt hàng', 'Đang giao', 'Đã giao hàng', 'Đã hủy'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      FirebaseFirestore.instance.collection('orders').doc(order.orderId).update({'status': val});
                                    }
                                  },
                                ),
                                if (order.note.isNotEmpty)
                                  Text('Ghi chú: ${order.note}', style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.red)),
                                const Divider(),
                              const Text('Sản phẩm:', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              ...order.items.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: Row(
                                  children: [
                                    const Icon(Icons.circle, size: 8),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(item.productName)),
                                    Text('x${item.quantity}'),
                                    const SizedBox(width: 16),
                                    Text('${(item.price * item.quantity).toStringAsFixed(0)}đ'),
                                  ],
                                ),
                              )),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  /// Parses the 'date' string "d/M/yyyy H:mm" or uses 'createdAt' ISO string.
  DateTime? _parseOrderDate(Map<String, dynamic> data) {
    // Ưu tiên createdAt nếu có
    if (data['createdAt'] != null) {
      try {
        return DateTime.parse(data['createdAt'] as String);
      } catch (_) {}
    }
    // Dự phòng: parse chuỗi date dạng "d/M/yyyy H:mm"
    final dateStr = data['date'] as String? ?? '';
    try {
      final parts = dateStr.split(' ');
      if (parts.length >= 2) {
        final dateParts = parts[0].split('/');
        final timeParts = parts[1].split(':');
        if (dateParts.length == 3 && timeParts.length == 2) {
          return DateTime(
            int.parse(dateParts[2]), // year
            int.parse(dateParts[1]), // month
            int.parse(dateParts[0]), // day
            int.parse(timeParts[0]), // hour
            int.parse(timeParts[1]), // minute
          );
        }
      }
    } catch (_) {}
    return null;
  }
}
