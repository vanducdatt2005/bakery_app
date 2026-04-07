import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final receiverController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDefaultAddress();
  }

  Future<void> loadDefaultAddress() async {
    final data = await AuthService.getDefaultAddress();
    setState(() {
      receiverController.text = data['receiver'] ?? '';
      phoneController.text = data['phone'] ?? '';
      addressController.text = data['address'] ?? '';
      noteController.text = data['note'] ?? '';
    });
  }

  Future<void> saveAddress() async {
    if (_formKey.currentState!.validate()) {
      final data = {
        'receiver': receiverController.text.trim(),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'note': noteController.text.trim(),
      };

      await AuthService.saveDefaultAddress(
        receiver: data['receiver']!,
        phone: data['phone']!,
        address: data['address']!,
        note: data['note']!,
      );

      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu địa chỉ làm mặc định')),
      );
      Navigator.pop(context, data);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Địa chỉ giao hàng'),
        backgroundColor: Colors.pink,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                  controller: receiverController,
                  decoration: const InputDecoration(labelText: 'Người nhận (*)', border: OutlineInputBorder()),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Bắt buộc nhập' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Số điện thoại (*)', border: OutlineInputBorder()),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Bắt buộc nhập';
                    final phoneRegExp = RegExp(r'^(0[3|5|7|8|9])+([0-9]{8})$');
                    if (!phoneRegExp.hasMatch(value.trim())) return 'Số điện thoại không hợp lệ (ví dụ: 098...)';
                    return null;
                  },
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Địa chỉ nhận hàng (*)', border: OutlineInputBorder()),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Bắt buộc nhập' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: noteController,
                  decoration: const InputDecoration(labelText: 'Ghi chú (Không bắt buộc)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: saveAddress,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, minimumSize: const Size(double.infinity, 50)),
                child: const Text('Lưu thông tin giao hàng',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
