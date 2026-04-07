import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import 'admin/admin_dashboard.dart';
import 'avatar_picker_screen.dart';
import 'change_password_screen.dart';
import 'default_address_screen.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'order_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> openAvatarPicker() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AvatarPickerScreen()),
    );

    if (result != null && result is String) {
      await AuthService.saveAvatar(result);
      if (mounted) context.read<UserProvider>().refresh();
    }
  }

  Future<void> logout() async {
    await AuthService.logout();
    if (!mounted) return;
    
    context.read<UserProvider>().clear();
    context.read<CartProvider>().clear();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> openEditProfile() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );

    if (result == true && mounted) {
      context.read<UserProvider>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final name = userProvider.name.isEmpty ? 'Chưa cập nhật tên' : userProvider.name;
    final email = userProvider.email;
    final phone = userProvider.phone.isEmpty ? 'Chưa cập nhật SĐT' : userProvider.phone;
    final avatarPath = userProvider.avatar;

    return SingleChildScrollView(
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                GestureDetector(
                  onTap: openAvatarPicker,
                  child: avatarPath.isEmpty
                      ? const CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.pink,
                          child:
                              Icon(Icons.person, size: 45, color: Colors.white),
                        )
                      : CircleAvatar(
                          radius: 45,
                          backgroundImage: AssetImage(avatarPath),
                        ),
                ),
                const SizedBox(height: 16),
                Text(name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text('Email: $email'),
                Text('SĐT: $phone'),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: openEditProfile,
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                  child: const Text('Sửa hồ sơ cá nhân',
                      style: TextStyle(color: Colors.white)),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple),
                  child: const Text('Đổi mật khẩu',
                      style: TextStyle(color: Colors.white)),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const DefaultAddressScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  child: const Text('Địa chỉ giao hàng mặc định',
                      style: TextStyle(color: Colors.white)),
                ),
                if (!userProvider.isAdmin)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const OrderHistoryScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                    child: const Text('Lịch sử đơn hàng',
                        style: TextStyle(color: Colors.white)),
                  ),
                if (userProvider.isAdmin)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AdminDashboard()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent),
                    child: const Text('⚙ Quản trị Hệ thống',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ElevatedButton(
                  onPressed: logout,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                  child: const Text('Đăng xuất',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
