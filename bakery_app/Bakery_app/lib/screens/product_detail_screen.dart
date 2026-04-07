import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import 'checkout_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final Future<void> Function() onAddToCart;
  final Future<void> Function()? onFavoriteChanged;

  const ProductDetailScreen({
    super.key,
    required this.product,
    required this.onAddToCart,
    this.onFavoriteChanged,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Future<void> buyNow(Product product) async {
    await context.read<CartProvider>().addItem(CartItem(product: product, quantity: 1));
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(total: product.price + 15000),
      ),
    );
  }

  Future<void> toggleFavorite() async {
    setState(() {
      widget.product.isFavorite = !widget.product.isFavorite;
    });

    if (widget.onFavoriteChanged != null) {
      await widget.onFavoriteChanged!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        backgroundColor: Colors.pink,
        actions: [
          IconButton(
            onPressed: toggleFavorite,
            icon: Icon(
              product.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: product.image.startsWith('http')
                          ? Image.network(
                              product.image,
                              width: double.infinity,
                              height: 260,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 260,
                                color: Colors.pink.shade50,
                                child: const Icon(Icons.cake, size: 80, color: Colors.pink),
                              ),
                            )
                          : Image.asset(
                              product.image,
                              width: double.infinity,
                              height: 260,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 260,
                                color: Colors.pink.shade50,
                                child: const Icon(Icons.cake, size: 80, color: Colors.pink),
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      product.name,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${product.price.toStringAsFixed(0)} VNĐ',
                      style: const TextStyle(
                        fontSize: 24,
                        color: Colors.pink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(product.description,
                        style: const TextStyle(fontSize: 16, height: 1.5)),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    blurRadius: 8,
                    color: Colors.black12,
                    offset: Offset(0, -2)),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await widget.onAddToCart();
                    },
                    icon: const Icon(Icons.shopping_cart, color: Colors.pink),
                    label: const Text('Thêm giỏ',
                        style: TextStyle(color: Colors.pink)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => buyNow(product),
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                    child: const Text('Mua ngay',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
