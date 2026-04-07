import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import 'checkout_screen.dart';
import 'product_detail_screen.dart';

class FavoriteScreen extends StatefulWidget {
  final List<Product> favoriteItems;
  final Future<void> Function() onChanged;

  const FavoriteScreen({
    super.key,
    required this.favoriteItems,
    required this.onChanged,
  });

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  Future<void> addToCart(Product product) async {
    await context.read<CartProvider>().addItem(CartItem(product: product, quantity: 1));
    await widget.onChanged();
  }

  Future<void> removeFavorite(Product product) async {
    setState(() {
      product.isFavorite = false;
    });
    await widget.onChanged();
  }

  Future<void> buyNow(Product product) async {
    await context.read<CartProvider>().addItem(CartItem(product: product, quantity: 1));
    await widget.onChanged();

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(total: product.price + 15000),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items =
        widget.favoriteItems.where((item) => item.isFavorite).toList();

    if (items.isEmpty) {
      return const Center(
        child: Text('Chưa có sản phẩm yêu thích'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(
                    product: item,
                    onAddToCart: () => addToCart(item),
                    onFavoriteChanged: widget.onChanged,
                  ),
                ),
              );
              setState(() {});
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: item.image.startsWith('http')
                        ? Image.network(
                            item.image,
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 90,
                              height: 90,
                              color: Colors.pink.shade50,
                              child: const Icon(Icons.cake, color: Colors.pink),
                            ),
                          )
                        : Image.asset(
                            item.image,
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 90,
                              height: 90,
                              color: Colors.pink.shade50,
                              child: const Icon(Icons.cake, color: Colors.pink),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('${item.price.toStringAsFixed(0)} VNĐ',
                            style: const TextStyle(
                                color: Colors.pink,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => addToCart(item),
                                child: const Text('Thêm giỏ'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => buyNow(item),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.pink),
                                child: const Text('Mua ngay',
                                    style: TextStyle(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => removeFavorite(item),
                    icon: const Icon(Icons.favorite, color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
