import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/order.dart';
import '../models/discount.dart';
import '../providers/cart_provider.dart';
import '../services/storage_service.dart';
import '../services/firestore_service.dart';
import 'address_screen.dart';
import 'order_success_screen.dart';
import '../services/auth_service.dart';

class CheckoutScreen extends StatefulWidget {
  final double total;

  const CheckoutScreen({super.key, required this.total});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Map<String, dynamic>? addressData;
  String selectedPayment = 'QR';
  
  // Discount state
  final TextEditingController _discountController = TextEditingController();
  List<Discount> availableDiscounts = [];
  Discount? appliedDiscount;
  double finalTotal = 0.0;
  
  @override
  void initState() {
    super.initState();
    finalTotal = widget.total;
    _loadDiscounts();
    _loadDefaultAddress();
  }

  Future<void> _loadDefaultAddress() async {
    final data = await AuthService.getDefaultAddress();
    if (data['address'] != null && data['address']!.isNotEmpty) {
      setState(() {
        addressData = data;
      });
    }
  }

  Future<void> _loadDiscounts() async {
    final discounts = await FirestoreService().getDiscountsOnce();
    setState(() {
      availableDiscounts = discounts.where((d) => d.isActive).toList();
    });
  }

  void _applyDiscount(Discount discount) {
    if (widget.total < discount.minOrder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đơn hàng cần tối thiểu ${discount.minOrder}đ để áp dụng mã này')),
      );
      return;
    }

    setState(() {
      appliedDiscount = discount;
      final discountAmount = discount.apply(widget.total);
      finalTotal = widget.total - discountAmount;
      if (finalTotal < 0) finalTotal = 0;
      _discountController.text = discount.code;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Áp dụng mã ${discount.code} thành công!')),
    );
  }

  void _removeDiscount() {
    setState(() {
      appliedDiscount = null;
      finalTotal = widget.total;
      _discountController.clear();
    });
  }

  Future<String> createOrder() async {
    final now = DateTime.now();
    final orderId = 'DH${now.millisecondsSinceEpoch.toString()}';

    final cartProvider = context.read<CartProvider>();
    final items = cartProvider.items.map((cartItem) {
      return OrderItem(
        productName: cartItem.product.name,
        productImage: cartItem.product.image,
        price: cartItem.product.price,
        quantity: cartItem.quantity,
        productId: cartItem.product.id,
      );
    }).toList();

    final order = Order(
      orderId: orderId,
      date: '${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
      total: finalTotal,
      status: 'Đã đặt hàng',
      paymentMethod: selectedPayment,
      receiver: addressData?['receiver'] ?? '',
      phone: addressData?['phone'] ?? '',
      address: addressData?['address'] ?? '',
      note: addressData?['note'] ?? 
          (appliedDiscount != null ? 'Sử dụng mã: ${appliedDiscount!.code}' : ''),
      items: items,
      createdAt: now,
    );

    await StorageService.saveOrder(order);
    return orderId;
  }

  Future<void> handleCheckout() async {
    if (addressData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập địa chỉ giao hàng')),
      );
      return;
    }

    final orderId = await createOrder();

    if (mounted) {
      await context.read<CartProvider>().clear();
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderId: orderId)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tìm các mã gợi ý áp dụng được
    final suggestedDiscounts = availableDiscounts.where((d) => widget.total >= d.minOrder).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.pink,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- TỔNG TIỀN ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.pink.shade200),
                ),
                child: Column(
                  children: [
                    Text(
                      'Tạm tính: ${widget.total.toStringAsFixed(0)} VNĐ',
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    if (appliedDiscount != null)
                      Text(
                        'Giảm giá: -${appliedDiscount!.apply(widget.total).toStringAsFixed(0)} VNĐ',
                        style: const TextStyle(fontSize: 16, color: Colors.green, fontWeight: FontWeight.bold),
                      ),
                    const Divider(),
                    Text(
                      'Tổng thanh toán: ${finalTotal.toStringAsFixed(0)} VNĐ',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.pink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- MÃ GIẢM GIÁ ---
              const Text('Mã giảm giá', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _discountController,
                      enabled: appliedDiscount == null,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'Nhập mã giảm giá...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (appliedDiscount == null)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                      onPressed: () {
                        final code = _discountController.text.toUpperCase();
                        final match = availableDiscounts.where((d) => d.code == code).toList();
                        if (match.isNotEmpty) {
                          _applyDiscount(match.first);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Mã giảm giá không hợp lệ hoặc đã hết hạn!')),
                          );
                        }
                      },
                      child: const Text('Áp dụng', style: TextStyle(color: Colors.white)),
                    )
                  else
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                      onPressed: _removeDiscount,
                      child: const Text('Hủy mã', style: TextStyle(color: Colors.white)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (suggestedDiscounts.isNotEmpty && appliedDiscount == null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mã dành cho bạn:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: suggestedDiscounts.map((d) {
                        return ActionChip(
                          label: Text('${d.code} (-${d.displayDiscount})', style: const TextStyle(fontSize: 12)),
                          backgroundColor: Colors.orange.shade100,
                          onPressed: () => _applyDiscount(d),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              const SizedBox(height: 24),

              // --- THANH TOÁN ---
              const Text('Phương thức thanh toán', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              RadioGroup<String>(
                groupValue: selectedPayment,
                onChanged: (value) {
                  setState(() => selectedPayment = value!);
                },
                child: Column(
                  children: [
                    RadioListTile<String>(
                      value: 'QR',
                      title: const Text('Chuyển khoản QR'),
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<String>(
                      value: 'COD',
                      title: const Text('Thanh toán khi nhận hàng'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),

              if (selectedPayment == 'QR') ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.pink.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header MoMo
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFFAE2070),
                            radius: 16,
                            child: Text('M',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Chuyển khoản MoMo',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFAE2070),
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // QR Code VietQR
                      Image.network(
                        'https://img.vietqr.io/image/momo-0352845296-compact2.png?amount=${finalTotal.toStringAsFixed(0)}&addInfo=Thanh toan don hang&accountName=VAN DUC DAT',
                        width: 200,
                        height: 200,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(
                            width: 200,
                            height: 200,
                            child: Center(
                              child: Text(
                                'Không thể tải mã QR.\nVui lòng kiểm tra mạng.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          );
                        },
                      ),

                      // SĐT MoMo
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.phone_iphone, size: 16, color: Color(0xFFAE2070)),
                          SizedBox(width: 4),
                          Text(
                            'SĐT MoMo: ',
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                          Text(
                            '0352 845 296',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFFAE2070),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'VAN DUC DAT',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Số tiền
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.pink.shade50,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${finalTotal.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} VNĐ',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFAE2070),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Quét mã QR bằng app MoMo để thanh toán',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],

              
              const SizedBox(height: 20),
              
              // --- ĐỊA CHỈ ---
              ElevatedButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddressScreen()),
                  );

                  if (result != null) {
                    setState(() {
                      addressData = result as Map<String, dynamic>;
                    });
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: const Text('Thiết lập địa chỉ giao hàng',
                    style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(height: 10),
              if (addressData != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Người nhận: ${addressData!['receiver']}'),
                        Text('SĐT: ${addressData!['phone']}'),
                        Text('Địa chỉ: ${addressData!['address']}'),
                        Text('Ghi chú: ${addressData!['note']}'),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: handleCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                   child: const Text('Xác nhận thanh toán',
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
