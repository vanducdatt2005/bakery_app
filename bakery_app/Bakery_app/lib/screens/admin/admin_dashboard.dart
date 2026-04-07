import 'package:flutter/material.dart';
import '../../services/chat_service.dart';
import '../../models/chat_session.dart';

import 'admin_product_screen.dart';
import 'admin_order_screen.dart';
import 'admin_discount_screen.dart';
import 'admin_inbox_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final ChatService _chatService = ChatService();

  final List<Widget> _screens = [
    const AdminProductScreen(),
    const AdminOrderScreen(),
    const AdminDiscountScreen(),
    const AdminInboxScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ChatSession>>(
      stream: _chatService.getInboxStream(),
      builder: (context, snapshot) {
        int totalUnread = 0;

        if (snapshot.hasData) {
          final sessions = snapshot.data!;
          totalUnread = sessions.fold(
            0,
            (sum, e) => sum + e.unreadCountForAdmin,
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Admin Dashboard',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.pink.shade800,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: _screens[_selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            selectedItemColor: Colors.pink.shade800,
            unselectedItemColor: Colors.grey,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.inventory),
                label: 'Quản lý SP',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long),
                label: 'Đơn hàng',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.percent),
                label: 'Khuyến mãi',
              ),

              // 🔥 ICON CHAT CÓ BADGE
              BottomNavigationBarItem(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.chat),

                    if (totalUnread > 0)
                      Positioned(
                        right: -6,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            totalUnread > 99 ? '99+' : '$totalUnread',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                label: 'Tin nhắn',
              ),
            ],
          ),
        );
      },
    );
  }
}