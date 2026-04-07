import 'package:flutter/material.dart';
import '../../models/discount.dart';
import '../../services/firestore_service.dart';

class AdminDiscountScreen extends StatefulWidget {
  const AdminDiscountScreen({super.key});

  @override
  State<AdminDiscountScreen> createState() => _AdminDiscountScreenState();
}

class _AdminDiscountScreenState extends State<AdminDiscountScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _bannerTitleController = TextEditingController();
  final TextEditingController _bannerSubtitleController = TextEditingController();

  void _showBannerDialog(Map<String, dynamic> data) {
    _bannerTitleController.text = data['title'] ?? '';
    _bannerSubtitleController.text = data['subtitle'] ?? '';
    bool isVisible = data['isVisible'] ?? false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Cấu hình Banner Khuyến mãi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Hiển thị trên Trang chủ'),
                value: isVisible,
                onChanged: (val) => setDialogState(() => isVisible = val),
              ),
              TextField(
                controller: _bannerTitleController,
                decoration: const InputDecoration(labelText: 'Tiêu đề'),
              ),
              TextField(
                controller: _bannerSubtitleController,
                decoration: const InputDecoration(labelText: 'Nội dung phụ'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _firestoreService.updateBannerSettings(
                  isVisible,
                  _bannerTitleController.text,
                  _bannerSubtitleController.text,
                );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDiscountDialog({Discount? discount}) {
    final isEditing = discount != null;

    final codeController = TextEditingController(text: discount?.code);
    final descController = TextEditingController(text: discount?.description);
    final valueController =
        TextEditingController(text: discount?.value.toString());
    final minOrderController =
        TextEditingController(text: discount?.minOrder.toString());

    String selectedType = discount?.type ?? 'percent';
    bool isActive = discount?.isActive ?? true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateBuilder) {
          return AlertDialog(
            title: Text(isEditing ? 'Sửa mã giảm giá' : 'Thêm mã giảm giá'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: codeController,
                    decoration: const InputDecoration(
                        labelText: 'Mã Code (VD: SALE20)'),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Mô tả ngắn'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration:
                        const InputDecoration(labelText: 'Loại giảm giá'),
                    items: const [
                      DropdownMenuItem(
                          value: 'percent', child: Text('Phần trăm (%)')),
                      DropdownMenuItem(
                          value: 'fixed', child: Text('Số tiền (VNĐ)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setStateBuilder(() => selectedType = val);
                      }
                    },
                  ),
                  TextField(
                    controller: valueController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: selectedType == 'percent'
                            ? 'Giảm (%)'
                            : 'Giảm (VNĐ)'),
                  ),
                  TextField(
                    controller: minOrderController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Đơn Tối Thiểu (VNĐ)'),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    title: const Text('Trạng thái hoạt động'),
                    value: isActive,
                    onChanged: (val) {
                      setStateBuilder(() => isActive = val);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final newDiscount = Discount(
                    id: discount?.id ?? '', // Sẽ được Firestore tạo id nếu rỗng
                    code: codeController.text.toUpperCase(),
                    type: selectedType,
                    value: double.tryParse(valueController.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0,
                    minOrder: double.tryParse(minOrderController.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0,
                    isActive: isActive,
                    description: descController.text,
                  );

                  if (isEditing) {
                    await _firestoreService.updateDiscount(
                        discount.id, newDiscount);
                  } else {
                    await _firestoreService.addDiscount(newDiscount);
                  }

                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Lưu'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _deleteDiscount(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa mã này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _firestoreService.deleteDiscount(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Banner Management Section
          StreamBuilder<Map<String, dynamic>>(
            stream: _firestoreService.getBannerSettings(),
            builder: (context, snapshot) {
              final data = snapshot.data ?? {};
              final isVisible = data['isVisible'] ?? false;
              return Card(
                color: Colors.pink.shade50,
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  leading: Icon(
                    isVisible ? Icons.visibility : Icons.visibility_off,
                    color: isVisible ? Colors.green : Colors.grey,
                  ),
                  title: const Text(
                    'Banner Khuyến mãi Trang chủ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(isVisible ? 'Đang hiển thị' : 'Đang ẩn'),
                  trailing: IconButton(
                    icon: const Icon(Icons.settings, color: Colors.pink),
                    onPressed: () => _showBannerDialog(data),
                  ),
                ),
              );
            },
          ),
          const Divider(),
          Expanded(
            child: StreamBuilder<List<Discount>>(
              stream: _firestoreService.getDiscounts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final discounts = snapshot.data ?? [];

                if (discounts.isEmpty) {
                  return const Center(child: Text('Chưa có mã giảm giá nào.'));
                }

                return ListView.builder(
                  itemCount: discounts.length,
                  itemBuilder: (context, index) {
                    final discount = discounts[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      child: ListTile(
                        title: Text(
                          discount.code,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        subtitle: Text(
                            '${discount.displayDiscount} (Đơn tối thiểu ${discount.minOrder})'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: discount.isActive,
                              onChanged: (val) => _firestoreService
                                  .toggleDiscount(discount.id, val),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () =>
                                  _showDiscountDialog(discount: discount),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteDiscount(discount.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showDiscountDialog(),
        backgroundColor: Colors.pink.shade800,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
