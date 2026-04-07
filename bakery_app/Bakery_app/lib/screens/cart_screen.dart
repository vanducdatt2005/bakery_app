import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/discount.dart';
import '../providers/cart_provider.dart';
import '../services/firestore_service.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final couponController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  Discount? _appliedDiscount;
  double shippingFee = 15000;

  Future<void> applyCoupon(double cartTotal) async {
    final code = couponController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    final allDiscounts = await _firestoreService.getDiscountsOnce();
    final match = allDiscounts.where(
      (d) => d.code.toUpperCase() == code && d.isActive,
    ).toList();

    if (match.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mã giảm giá không hợp lệ hoặc đã hết hạn.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _appliedDiscount = null);
      return;
    }

    final discount = match.first;

    if (cartTotal < discount.minOrder) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đơn hàng chưa đủ điều kiện! Cần tối thiểu '
              '${discount.minOrder.toStringAsFixed(0)} VNĐ để dùng mã này.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
      setState(() => _appliedDiscount = null);
      return;
    }

    setState(() => _appliedDiscount = discount);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Áp dụng "${discount.code}" thành công! ${discount.displayDiscount}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final cartItems = cartProvider.items;
    
    if (cartItems.isEmpty) {
      return const Center(child: Text('Giỏ hàng đang trống'));
    }

    final totalPrice = cartProvider.total;
    final discountAmount = _appliedDiscount != null
        ? _appliedDiscount!.apply(totalPrice)
        : 0.0;
    final finalPrice = totalPrice - discountAmount + shippingFee;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: cartItems.length,
              itemBuilder: (context, index) {
                final item = cartItems[index];
                return Card(
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.product.image.startsWith('http')
                          ? Image.network(
                              item.product.image,
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildErrorImage(),
                            )
                          : Image.asset(
                              item.product.image,
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildErrorImage(),
                            ),
                    ),
                    title: Text(item.product.name),
                    subtitle:
                        Text('${item.product.price.toStringAsFixed(0)} VNĐ'),
                    trailing: SizedBox(
                      width: 120,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              cartProvider.updateQuantity(
                                  item.product.id, item.quantity - 1);
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('${item.quantity}'),
                          IconButton(
                            onPressed: () {
                              cartProvider.updateQuantity(
                                  item.product.id, item.quantity + 1);
                            },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          TextField(
            controller: couponController,
            decoration: InputDecoration(
              labelText: 'Nhập mã giảm giá',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => applyCoupon(totalPrice),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Áp dụng mã',
                  style: TextStyle(color: Colors.white)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tiền hàng'),
                      Text('${totalPrice.toStringAsFixed(0)} VNĐ')
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Giảm giá'),
                      Text('-${discountAmount.toStringAsFixed(0)} VNĐ')
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Phí giao hàng'),
                      Text('${shippingFee.toStringAsFixed(0)} VNĐ')
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tổng thanh toán',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(
                        '${finalPrice.toStringAsFixed(0)} VNĐ',
                        style: const TextStyle(
                            fontSize: 18,
                            color: Colors.pink,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CheckoutScreen(total: finalPrice)),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              child: const Text('Thanh toán ngay',
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorImage() {
    return Container(
      width: 50,
      height: 50,
      color: Colors.pink.shade50,
      child: const Icon(Icons.cake, color: Colors.pink, size: 24),
    );
  }
}
