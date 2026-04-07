import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/user_provider.dart';
import '../services/storage_service.dart';
import '../services/firestore_service.dart';
import '../services/chat_service.dart';
import '../models/chat_session.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'favorite_screen.dart';
import 'product_detail_screen.dart';
import 'profile_screen.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String searchText = '';
  String selectedCategory = 'Tất cả';
  int selectedIndex = 0;
  List<int> favoriteIds = [];
  Stream<ChatSession?>? _customerChatStream;
  String? _lastUserEmail;

  final FirestoreService _firestoreService = FirestoreService();

  final List<String> categories = [
    'Tất cả',
    'Bánh',
    'Kẹo',
    'Chocolate',
    'Đồ uống',
  ];


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProvider>().loadUser();
      context.read<CartProvider>().loadFromFirestore();
      loadSavedData();
    });
  }

  Future<void> loadSavedData() async {
    final ids = await StorageService.getFavoriteIds();
    if (mounted) {
      setState(() {
        favoriteIds = ids;
      });
    }
  }

  Future<void> saveFavorites(List<Product> allProducts) async {
    final ids =
        allProducts.where((p) => p.isFavorite).map((e) => e.id).toList();
    favoriteIds = ids;
    await StorageService.saveFavoriteIds(ids);
  }

  List<Product> filterProducts(List<Product> products) {
    return products.where((product) {
      final matchSearch =
          product.name.toLowerCase().contains(searchText.toLowerCase());
      final matchCategory = selectedCategory == 'Tất cả'
          ? true
          : product.category == selectedCategory;
      return matchSearch && matchCategory;
    }).toList();
  }

  Future<void> toggleFavorite(
      Product product, List<Product> allProducts) async {
    setState(() {
      product.isFavorite = !product.isFavorite;
      if (product.isFavorite) {
        if (!favoriteIds.contains(product.id)) favoriteIds.add(product.id);
      } else {
        favoriteIds.remove(product.id);
      }
    });
    await saveFavorites(allProducts);
  }

  Future<void> addToCart(Product product) async {
    await context
        .read<CartProvider>()
        .addItem(CartItem(product: product, quantity: 1));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} đã thêm vào giỏ hàng')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().count;
    final userProvider = context.watch<UserProvider>();
    final userEmail = userProvider.email.isEmpty ? 'guest@sweetshop.com' : userProvider.email;

    if (_customerChatStream == null || _lastUserEmail != userEmail) {
      _lastUserEmail = userEmail;
      _customerChatStream = ChatService().getCustomerSessionStream(userEmail);
    }


    return StreamBuilder<List<Product>>(
      stream: _firestoreService.getProducts(),
      builder: (context, snapshot) {
        // Gắn isFavorite dựa vào favoriteIds đã lưu
        final allProducts = (snapshot.data ?? []).map((p) {
          p.isFavorite = favoriteIds.contains(p.id);
          return p;
        }).toList();

        final favoriteItems = allProducts.where((p) => p.isFavorite).toList();

        final pages = [
          buildHomePage(allProducts),
          FavoriteScreen(
            favoriteItems: favoriteItems,
            onChanged: () async {
              await saveFavorites(allProducts);
              if (mounted) setState(() {});
            },
          ),
          const CartScreen(),
          const ProfileScreen(),
        ];

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.pink,
            title:
                const Text('Sweet Shop', style: TextStyle(color: Colors.white)),
            centerTitle: true,
            actions: [
              Stack(
                children: [
                  IconButton(
                    onPressed: () {
                      setState(() {
                        selectedIndex = 2;
                      });
                    },
                    icon: const Icon(Icons.shopping_cart, color: Colors.white),
                  ),
                  if (cartCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$cartCount',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: pages[selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: selectedIndex,
            selectedItemColor: Colors.pink,
            unselectedItemColor: Colors.grey,
            onTap: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.home), label: 'Trang chủ'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.favorite), label: 'Yêu thích'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.shopping_cart), label: 'Giỏ hàng'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.person), label: 'Hồ sơ'),
            ],
          ),
          floatingActionButton: (selectedIndex == 0 && !userProvider.isAdmin) ? StreamBuilder<ChatSession?>(
            stream: _customerChatStream,
            builder: (context, chatSnapshot) {
              final int unreadCount = chatSnapshot.data?.unreadCountForCustomer ?? 0;
              return FloatingActionButton(
                backgroundColor: Colors.pink,
                foregroundColor: Colors.white,
                elevation: 4,
                heroTag: 'chat_fab',
                onPressed: () {
                  final userName = userProvider.name.isEmpty ? 'Guest' : userProvider.name;
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        chatId: userEmail,
                        currentUserId: userEmail,
                        title: 'Chat với Admin ($userName)',
                        userName: userName,
                        userEmail: userEmail,
                      ),
                    ),
                  );
                },
                child: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
                  child: const Icon(Icons.chat_bubble_outline),
                ),
              );
            }
          ) : null,
        );
      },
    );
  }

  Widget buildHomePage(List<Product> allProducts) {
    final filtered = filterProducts(allProducts);

    return Column(
      children: [
        StreamBuilder<Map<String, dynamic>>(
          stream: _firestoreService.getBannerSettings(),
          builder: (context, snapshot) {
            final data = snapshot.data ?? {};
            final isVisible = data['isVisible'] ?? false;
            if (!isVisible) return const SizedBox.shrink();

            return Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFB6C1), Color(0xFFFFD1DC)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['title'] ?? 'Khuyến mãi cuối tuần',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data['subtitle'] ?? 'Giảm 20% cho đơn từ 200.000 VNĐ',
                    style: const TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Tìm kiếm đồ ngọt...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) {
              setState(() {
                searchText = value;
              });
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = selectedCategory == category;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedCategory = category;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.pink : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.pink),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: allProducts.isEmpty && filtered.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.pink))
              : filtered.isEmpty
                  ? const Center(child: Text('Không tìm thấy sản phẩm'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.68,
                      ),
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        return ProductCard(
                          product: product,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProductDetailScreen(
                                  product: product,
                                  onAddToCart: () async => addToCart(product),
                                  onFavoriteChanged: () async {
                                    await saveFavorites(allProducts);
                                    if (mounted) setState(() {});
                                  },
                                ),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                          onFavorite: () async =>
                              toggleFavorite(product, allProducts),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
