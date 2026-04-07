import 'package:cloud_firestore/cloud_firestore.dart';

class ChatSession {
  final String id;
  final String? customerId;
  final String? adminId;

  final String userName;
  final String userEmail;
  final String userAvatar;

  final String lastMessage;
  final DateTime lastMessageTime;

  final int unreadCountForAdmin;
  final int unreadCountForCustomer;

  ChatSession({
    required this.id,
    this.customerId,
    this.adminId,
    required this.userName,
    required this.userEmail,
    required this.userAvatar,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCountForAdmin = 0,
    this.unreadCountForCustomer = 0,
  });

  factory ChatSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return ChatSession(
      id: doc.id,
      customerId: data['customerId']?.toString(),
      adminId: data['adminId']?.toString(),
      userName: data['userName']?.toString() ?? 'Không tên',
      userEmail: data['userEmail']?.toString() ?? doc.id,
      userAvatar: data['userAvatar']?.toString() ?? '',
      lastMessage: data['lastMessage']?.toString() ?? '',
      lastMessageTime: _parseTimestamp(data['lastMessageTime']),
      unreadCountForAdmin: _parseInt(data['unreadCountForAdmin']),
      unreadCountForCustomer: _parseInt(data['unreadCountForCustomer']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'adminId': adminId,
      'userName': userName,
      'userEmail': userEmail,
      'userAvatar': userAvatar,
      'lastMessage': lastMessage,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'unreadCountForAdmin': unreadCountForAdmin,
      'unreadCountForCustomer': unreadCountForCustomer,
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}