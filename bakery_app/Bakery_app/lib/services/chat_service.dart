import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/message.dart';
import '../models/chat_session.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String adminEmail = 'admin@sweetshop.com';

  // ⚠️ Thay bằng server key thật nếu bạn muốn test push theo cách này
  final String serverKey = 'YOUR_SERVER_KEY_HERE';

  // ========================
  // STREAM TIN NHẮN
  // ========================
  Stream<List<Message>> getMessagesStream(String chatId) {
    final normalizedChatId = chatId.trim().toLowerCase();

    return _db
        .collection('chats')
        .doc(normalizedChatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Message.fromFirestore(doc)).toList(),
        );
  }

  // ========================
  // STREAM DANH SÁCH INBOX ADMIN
  // ========================
  Stream<List<ChatSession>> getInboxStream() {
    return _db
        .collection('chats')
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatSession.fromFirestore(doc))
              .toList(),
        );
  }

  // ========================
  // STREAM CHAT SESSION CỦA CUSTOMER
  // ========================
  Stream<ChatSession?> getCustomerSessionStream(String chatId) {
    if (chatId.isEmpty) return Stream.value(null);
    return _db
        .collection('chats')
        .doc(chatId.trim().toLowerCase())
        .snapshots()
        .map((snapshot) =>
            snapshot.exists ? ChatSession.fromFirestore(snapshot) : null);
  }

  // ========================
  // GỬI TIN NHẮN
  // ========================
  Future<void> sendMessage(
    String chatId,
    String senderId,
    String text, {
    String? userName,
    String? userEmail,
    String? userAvatar,
  }) async {
    final String normalizedChatId = chatId.trim().toLowerCase();
    final String normalizedSenderId = senderId.trim().toLowerCase();
    final bool isSenderAdmin = normalizedSenderId == adminEmail;

    final messageRef = _db
        .collection('chats')
        .doc(normalizedChatId)
        .collection('messages')
        .doc();

    final chatDocRef = _db.collection('chats').doc(normalizedChatId);

    final batch = _db.batch();

    // 1. Lưu tin nhắn
    batch.set(messageRef, {
      'chatId': normalizedChatId,
      'senderId': normalizedSenderId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
    });

    // 2. Xác định customerId
    final String customerId =
        isSenderAdmin ? normalizedChatId : normalizedSenderId;

    // 3. Cập nhật phiên chat
    final Map<String, dynamic> chatData = {
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'customerId': customerId,
      'adminId': adminEmail,
      'unreadCountForAdmin': FieldValue.increment(isSenderAdmin ? 0 : 1),
      'unreadCountForCustomer': FieldValue.increment(isSenderAdmin ? 1 : 0),
    };

    if (userName != null && userName.trim().isNotEmpty) {
      chatData['userName'] = userName.trim();
    }

    if (userEmail != null && userEmail.trim().isNotEmpty) {
      chatData['userEmail'] = userEmail.trim().toLowerCase();
    }

    if (userAvatar != null) {
      chatData['userAvatar'] = userAvatar;
    }

    batch.set(chatDocRef, chatData, SetOptions(merge: true));

    await batch.commit();

    // 4. Gửi notification
    await _sendNotification(normalizedChatId, normalizedSenderId, text);
  }

  // ========================
  // RESET UNREAD KHI MỞ CHAT
  // ========================
  Future<void> markChatAsRead(String chatId, String currentUserId) async {
    final String normalizedChatId = chatId.trim().toLowerCase();
    final String normalizedCurrentUserId = currentUserId.trim().toLowerCase();
    final bool isAdmin = normalizedCurrentUserId == adminEmail;

    await _db.collection('chats').doc(normalizedChatId).set({
      if (isAdmin) 'unreadCountForAdmin': 0,
      if (!isAdmin) 'unreadCountForCustomer': 0,
    }, SetOptions(merge: true));
  }

  // ========================
  // GỬI FCM
  // ========================
  Future<void> _sendNotification(
    String chatId,
    String senderId,
    String text,
  ) async {
    try {
      final chatDoc = await _db.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) return;

      final data = chatDoc.data();
      if (data == null) return;

      final String? customerId = data['customerId']?.toString().toLowerCase();
      final String? adminId = data['adminId']?.toString().toLowerCase();

      final String? receiverId =
          senderId == adminId ? customerId : adminId;

      if (receiverId == null || receiverId.isEmpty) {
        debugPrint('Không xác định được receiverId');
        return;
      }

      final userDoc = await _db.collection('users').doc(receiverId).get();

      if (!userDoc.exists) {
        debugPrint('Không tìm thấy user nhận: $receiverId');
        return;
      }

      final userData = userDoc.data();
      if (userData == null) return;

      final String? token = userData['fcmToken']?.toString();

      if (token == null || token.isEmpty) {
        debugPrint('User $receiverId chưa có fcmToken');
        return;
      }

      if (serverKey == 'YOUR_SERVER_KEY_HERE') {
        debugPrint('Bạn chưa thay serverKey thật nên notification chưa gửi được');
        return;
      }

      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$serverKey',
        },
        body: jsonEncode({
          'to': token,
          'notification': {
            'title': 'Tin nhắn mới',
            'body': text,
          },
          'data': {
            'chatSessionId': chatId,
          }
        }),
      );

      debugPrint('FCM status: ${response.statusCode}');
      debugPrint('FCM body: ${response.body}');
    } catch (e) {
      debugPrint('Lỗi gửi notification: $e');
    }
  }
}