import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class UserProvider extends ChangeNotifier {
  String _name = '';
  String _email = '';
  String _phone = '';
  String _avatar = '';
  bool _isAdmin = false;

  String get name => _name;
  String get email => _email;
  String get phone => _phone;
  String get avatar => _avatar;
  bool get isAdmin => _isAdmin;
  bool get isLoggedIn => _email.isNotEmpty;

  Future<void> loadUser() async {
    // Dùng getUserInfoFull() để chỉ đọc Firestore 1 lần thay vì 2 lần
    final info = await AuthService.getUserInfoFull();
    _name = info['name'] ?? '';
    _email = info['email'] ?? '';
    _phone = info['phone'] ?? '';
    _avatar = info['avatar'] ?? '';
    _isAdmin = info['isAdmin'] as bool? ?? false;
    notifyListeners();
  }

  Future<void> refresh() async => loadUser();

  void clear() {
    _name = '';
    _email = '';
    _phone = '';
    _avatar = '';
    _isAdmin = false;
    notifyListeners();
  }
}
