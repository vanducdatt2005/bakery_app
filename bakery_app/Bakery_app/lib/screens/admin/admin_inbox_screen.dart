import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/chat_session.dart';
import '../../services/chat_service.dart';
import '../chat_screen.dart';

class AdminInboxScreen extends StatelessWidget {
  const AdminInboxScreen({super.key});

  static const String adminEmail = 'admin@sweetshop.com';

  @override
  Widget build(BuildContext context) {
    final ChatService chatService = ChatService();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tin nhắn của khách',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<ChatSession>>(
        stream: chatService.getInboxStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Lỗi tải danh sách tin nhắn.'),
            );
          }

          final sessions = snapshot.data ?? [];

          if (sessions.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có khách hàng nào nhắn tin.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          return ListView.separated(
            itemCount: sessions.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final session = sessions[index];
              final timeStr =
                  DateFormat('HH:mm dd/MM').format(session.lastMessageTime);

              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: Colors.pink.shade100,
                  backgroundImage: session.userAvatar.isNotEmpty
                      ? NetworkImage(session.userAvatar)
                      : null,
                  child: session.userAvatar.isEmpty
                      ? const Icon(Icons.person, color: Colors.pink)
                      : null,
                ),
                title: Text(
                  session.userName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: session.unreadCountForAdmin > 0
                        ? Colors.black
                        : Colors.black87,
                  ),
                ),
                subtitle: Text(
                  session.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: session.unreadCountForAdmin > 0
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: session.unreadCountForAdmin > 0
                        ? Colors.black87
                        : Colors.grey.shade700,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      timeStr,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (session.unreadCountForAdmin > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${session.unreadCountForAdmin}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                onTap: () async {
                  await chatService.markChatAsRead(
                    session.id,
                    adminEmail,
                  );

                  if (!context.mounted) return;

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        chatId: session.id,
                        currentUserId: adminEmail,
                        title: 'Chat với ${session.userName}',
                        userName: session.userName,
                        userEmail: session.userEmail,
                        userAvatar: session.userAvatar,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}