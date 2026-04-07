import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class DefaultAddressScreen extends StatefulWidget {
  const DefaultAddressScreen({super.key});

  @override
  State<DefaultAddressScreen> createState() => _DefaultAddressScreenState();
}

class _DefaultAddressScreenState extends State<DefaultAddressScreen> {
  final receiverController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadAddress();
  }

  Future<void> loadAddress() async {
    final data = await AuthService.getDefaultAddress();
    setState(() {
      receiverController.text = data['receiver'] ?? '';
      phoneController.text = data['phone'] ?? '';
      addressController.text = data['address'] ?? '';
      noteController.text = data['note'] ?? '';
    });
  }

  Future<void> saveAddress() async {
    await AuthService.saveDefaultAddress(
      receiver: receiverController.text.trim(),
      phone: phoneController.text.trim(),
      address: addressController.text.trim(),
      note: noteController.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Địa chỉ mặc định'),
        backgroundColor: Colors.pink,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            TextField(
                controller: receiverController,
                decoration: const InputDecoration(labelText: 'Người nhận')),
            TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Số điện thoại')),
            TextField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Địa chỉ')),
            TextField(
                controller: noteController,
                decoration: const InputDecoration(labelText: 'Ghi chú')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: saveAddress,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
              child: const Text('Lưu địa chỉ',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
