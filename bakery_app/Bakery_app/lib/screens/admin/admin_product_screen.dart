import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/firestore_service.dart';

class AdminProductScreen extends StatefulWidget {
  const AdminProductScreen({super.key});

  @override
  State<AdminProductScreen> createState() => _AdminProductScreenState();
}

class _AdminProductScreenState extends State<AdminProductScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  String _searchQuery = '';
  String _selectedCategory = 'Tất cả';

  final List<String> categories = [
    'Tất cả',
    'Bánh',
    'Kẹo',
    'Chocolate',
    'Đồ uống'
  ];

  void _showProductDialog({Map<String, dynamic>? productMap}) {
    final isEditing = productMap != null;
    final Product? product = isEditing
        ? Product(
            id: productMap['id'] ?? 0,
            name: productMap['name'] ?? '',
            image: productMap['image'] ?? '',
            price: (productMap['price'] as num?)?.toDouble() ?? 0.0,
            description: productMap['description'] ?? '',
            category: productMap['category'] ?? 'Bánh',
            rating: (productMap['rating'] as num?)?.toDouble() ?? 5.0,
            reviewCount: productMap['reviewCount'] ?? 0,
          )
        : null;

    final nameController = TextEditingController(text: product?.name);
    final imageController = TextEditingController(text: product?.image);
    final priceController =
        TextEditingController(text: product?.price.toString());
    final descController = TextEditingController(text: product?.description);
    String selectedCategory =
        product?.category != null && categories.contains(product!.category)
            ? product.category
            : 'Bánh';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateBuilder) {
          return AlertDialog(
            title: Text(isEditing ? 'Sửa sản phẩm' : 'Thêm sản phẩm'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (imageController.text.isNotEmpty &&
                      imageController.text.startsWith('http'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imageController.text,
                          height: 100,
                          width: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.image_not_supported,
                                  size: 50, color: Colors.grey),
                        ),
                      ),
                    ),
                  TextField(
                    controller: imageController,
                    decoration:
                        const InputDecoration(labelText: 'Link ảnh (URL)'),
                    onChanged: (val) => setStateBuilder(
                        () {}), // Trigger rebuild to update preview
                  ),
                  TextField(
                    controller: nameController,
                    decoration:
                        const InputDecoration(labelText: 'Tên sản phẩm'),
                  ),
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Giá (VNĐ)'),
                  ),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Mô tả'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: categories.where((c) => c != 'Tất cả').map((cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setStateBuilder(() => selectedCategory = val);
                      }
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
                  if (nameController.text.isEmpty ||
                      priceController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Vui lòng nhập đủ tên và giá')));
                    return;
                  }

                  final newProduct = Product(
                    id: product?.id ?? DateTime.now().millisecondsSinceEpoch,
                    name: nameController.text.trim(),
                    image: imageController.text.trim(),
                    price: double.tryParse(priceController.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0,
                    description: descController.text.trim(),
                    category: selectedCategory,
                    rating: 0,
                    reviewCount: 0,
                  );

                  if (isEditing) {
                    await _firestoreService.updateProduct(
                        productMap['docId'], newProduct);
                  } else {
                    await _firestoreService.addProduct(newProduct);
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

  Future<void> _deleteProduct(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa sản phẩm này?'),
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
      await _firestoreService.deleteProduct(docId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.pink.shade800,
        onPressed: _showProductDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _firestoreService.getProductsWithId(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final products = snapshot.data ?? [];

          // Filter products
          final filteredProducts = products.where((p) {
            final matchesCategory = _selectedCategory == 'Tất cả' ||
                p['category'] == _selectedCategory;
            final matchesSearch = p['name']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
            return matchesCategory && matchesSearch;
          }).toList();

          return Column(
            children: [
              // --- STATS HEADER ---
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.pink.shade50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(
                        'Tổng SP', products.length.toString(), Icons.inventory),
                    _buildStatItem(
                        'Bánh',
                        products
                            .where((p) => p['category'] == 'Bánh')
                            .length
                            .toString(),
                        Icons.cake),
                    _buildStatItem(
                        'Kẹo & Nước',
                        products
                            .where((p) =>
                                p['category'] == 'Kẹo' ||
                                p['category'] == 'Đồ uống')
                            .length
                            .toString(),
                        Icons.local_cafe),
                  ],
                ),
              ),

              // --- FILTER & SEARCH ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        decoration: InputDecoration(
                            hintText: 'Tìm...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 0)),
                        onChanged: (val) => setState(() => _searchQuery = val),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _selectedCategory,
                        decoration: InputDecoration(
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 0)),
                        items: categories
                            .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c, 
                                  style: const TextStyle(fontSize: 13),
                                  overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCategory = val);
                          }
                        },
                      ),
                    )
                  ],
                ),
              ),

              // --- PRODUCT LIST ---
              Expanded(
                child: filteredProducts.isEmpty
                    ? const Center(
                        child: Text('Không tìm thấy sản phẩm phù hợp'))
                    : ListView.builder(
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = filteredProducts[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            elevation: 2,
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: product['image']
                                        .toString()
                                        .startsWith('http')
                                    ? Image.network(product['image'],
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.cake))
                                    : Image.asset(product['image'],
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.cake)),
                              ),
                              title: Text(product['name'],
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${product['price']} đ - ${product['category']}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.blue),
                                    onPressed: () =>
                                        _showProductDialog(productMap: product),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () =>
                                        _deleteProduct(product['docId']),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.pink, size: 28),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.pink)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
