import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static CollectionReference get _usersRef => _db.collection('users');

  static const String _adminEmail = 'admin@sweetshop.com';

  // ─── AUTH STATE ───────────────────────────────────────────

  static User? get currentUser => _auth.currentUser;

  static Future<bool> isLoggedIn() async {
    return _auth.currentUser != null;
  }

  static Future<String?> getCurrentUserEmail() async {
    return _auth.currentUser?.email;
  }

  // ─── REGISTER ─────────────────────────────────────────────

  static Future<String?> registerUser({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final normalizedName = name.trim();
      final normalizedPhone = phone.trim();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password.trim(),
      );

      await credential.user?.updateDisplayName(normalizedName);

      final bool isAdminUser = normalizedEmail == _adminEmail;
      final String? fcmToken = await _getSafeFcmToken();

      await _usersRef.doc(normalizedEmail).set({
        'name': normalizedName,
        'email': normalizedEmail,
        'phone': normalizedPhone,
        'avatar': '',
        'defaultAddress': null,
        'cart': [],
        'favorites': [],
        'isAdmin': isAdminUser,
        'role': isAdminUser ? 'admin' : 'customer',
        'fcmToken': fcmToken,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Tài khoản email này đã được đăng ký!';
        case 'invalid-email':
          return 'Email không hợp lệ.';
        case 'weak-password':
          return 'Mật khẩu phải có ít nhất 6 ký tự.';
        default:
          return 'Đăng ký thất bại: ${e.message}';
      }
    } catch (e) {
      return 'Đã xảy ra lỗi: $e';
    }
  }

  // ─── LOGIN ────────────────────────────────────────────────

  static Future<String?> login(String email, String password) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();

      await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password.trim(),
      );

      await _ensureUserDocumentExists(normalizedEmail);
      await _saveCurrentUserFcmToken();

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Sai email hoặc mật khẩu';
        case 'user-disabled':
          return 'Tài khoản đã bị vô hiệu hóa.';
        case 'too-many-requests':
          return 'Quá nhiều lần thử. Vui lòng thử lại sau.';
        default:
          return 'Đăng nhập thất bại: ${e.message}';
      }
    } catch (e) {
      return 'Đã xảy ra lỗi: $e';
    }
  }

  // ─── LOGOUT ───────────────────────────────────────────────

  static Future<void> logout() async {
    await _clearCurrentUserFcmToken();
    await _auth.signOut();
  }

  // ─── PASSWORD ────────────────────────────────────────────

  static Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return 'Không tìm thấy tài khoản với email này.';
      }
      return 'Lỗi: ${e.message}';
    }
  }

  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) return 'Chưa đăng nhập.';

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Mật khẩu hiện tại không đúng.';
      }
      return 'Lỗi: ${e.message}';
    }
  }

  // ─── USER PROFILE (FIRESTORE) ─────────────────────────────

  static Future<Map<String, String>> getUserInfo() async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      return {'name': '', 'email': '', 'phone': '', 'avatar': ''};
    }

    final doc = await _usersRef.doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'name': (data['name'] ?? '').toString(),
        'email': (data['email'] ?? email).toString(),
        'phone': (data['phone'] ?? '').toString(),
        'avatar': (data['avatar'] ?? '').toString(),
      };
    }

    return {'name': '', 'email': email, 'phone': '', 'avatar': ''};
  }

  static Future<bool> isAdmin() async {
    final email = _auth.currentUser?.email;
    if (email == null) return false;

    final doc = await _usersRef.doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      return data['isAdmin'] == true || email.toLowerCase() == _adminEmail;
    }
    return false;
  }

  static Future<Map<String, dynamic>> getUserInfoFull() async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      return {
        'name': '',
        'email': '',
        'phone': '',
        'avatar': '',
        'isAdmin': false,
        'role': 'customer',
        'fcmToken': null,
      };
    }

    final doc = await _usersRef.doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'name': data['name'] ?? '',
        'email': data['email'] ?? email,
        'phone': data['phone'] ?? '',
        'avatar': data['avatar'] ?? '',
        'isAdmin': data['isAdmin'] == true || email.toLowerCase() == _adminEmail,
        'role': data['role'] ?? ((data['isAdmin'] == true) ? 'admin' : 'customer'),
        'fcmToken': data['fcmToken'],
      };
    }

    return {
      'name': '',
      'email': email,
      'phone': '',
      'avatar': '',
      'isAdmin': false,
      'role': 'customer',
      'fcmToken': null,
    };
  }

  static Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) return;

    await _auth.currentUser?.updateDisplayName(name);
    await _usersRef.doc(email.toLowerCase()).update({
      'name': name,
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> saveAvatar(String avatarPath) async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) return;

    await _usersRef.doc(email.toLowerCase()).update({
      'avatar': avatarPath,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> saveDefaultAddress({
    required String receiver,
    required String phone,
    required String address,
    required String note,
  }) async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) return;

    await _usersRef.doc(email.toLowerCase()).update({
      'defaultAddress': {
        'receiver': receiver,
        'phone': phone,
        'address': address,
        'note': note,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<Map<String, String>> getDefaultAddress() async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      return {'receiver': '', 'phone': '', 'address': '', 'note': ''};
    }

    final doc = await _usersRef.doc(email.toLowerCase()).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final addressData = data['defaultAddress'];
      if (addressData != null && addressData is Map) {
        return {
          'receiver': (addressData['receiver'] ?? '').toString(),
          'phone': (addressData['phone'] ?? '').toString(),
          'address': (addressData['address'] ?? '').toString(),
          'note': (addressData['note'] ?? '').toString(),
        };
      }
    }

    return {'receiver': '', 'phone': '', 'address': '', 'note': ''};
  }

  // ─── FCM TOKEN ────────────────────────────────────────────

  static Future<void> refreshFcmToken() async {
    await _saveCurrentUserFcmToken();
  }

  static Future<void> _saveCurrentUserFcmToken() async {
    final user = _auth.currentUser;
    final email = user?.email?.toLowerCase();

    if (user == null || email == null || email.isEmpty) return;

    try {
      final token = await _getSafeFcmToken();

      await _usersRef.doc(email).set({
        'email': email,
        'name': user.displayName ?? '',
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      await _usersRef.doc(email).set({
        'email': email,
        'name': user.displayName ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  static Future<void> _clearCurrentUserFcmToken() async {
    final email = _auth.currentUser?.email?.toLowerCase();
    if (email == null || email.isEmpty) return;

    await _usersRef.doc(email).set({
      'fcmToken': null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<String?> _getSafeFcmToken() async {
    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (Platform.isIOS) {
      String? apnsToken = await messaging.getAPNSToken();

      int retry = 0;
      while (apnsToken == null && retry < 10) {
        await Future.delayed(const Duration(seconds: 1));
        apnsToken = await messaging.getAPNSToken();
        retry++;
      }

      if (apnsToken == null) {
        return null;
      }
    }

    return await messaging.getToken();
  }

  // ─── HELPERS ──────────────────────────────────────────────

  static Future<void> _ensureUserDocumentExists(String email) async {
    final normalizedEmail = email.toLowerCase();
    final doc = await _usersRef.doc(normalizedEmail).get();

    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final bool isAdminUser =
          data['isAdmin'] == true || normalizedEmail == _adminEmail;

      await _usersRef.doc(normalizedEmail).set({
        'email': normalizedEmail,
        'isAdmin': isAdminUser,
        'role': isAdminUser ? 'admin' : 'customer',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    final firebaseUser = _auth.currentUser;

    await _usersRef.doc(normalizedEmail).set({
      'name': firebaseUser?.displayName ?? '',
      'email': normalizedEmail,
      'phone': '',
      'avatar': '',
      'defaultAddress': null,
      'cart': [],
      'favorites': [],
      'isAdmin': normalizedEmail == _adminEmail,
      'role': normalizedEmail == _adminEmail ? 'admin' : 'customer',
      'fcmToken': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<String> getLastRegisteredEmail() async => '';
}