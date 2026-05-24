import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:petso/src/core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';

class ChatPage extends StatefulWidget {
  final String partnerName;
  const ChatPage({super.key, required this.partnerName});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final chatId = widget.partnerName;

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: uid == null
              ? null
              : FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('chats')
                    .doc(chatId)
                    .snapshots(),
          builder: (context, snapshot) {
            final title =
                snapshot.data?.data()?['title'] as String? ?? 'Conversation';
            return Row(
              children: [
                CircleAvatar(
                  radius: 18.r,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: const Icon(Icons.person, color: AppColors.primary),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18.sp),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: uid == null
          ? const Center(child: Text('Login is required to send messages.'))
          : Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('chats')
                        .doc(chatId)
                        .collection('messages')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text(snapshot.error.toString()));
                      }
                      final messages = snapshot.data?.docs ?? [];
                      if (messages.isEmpty) {
                        return const Center(child: Text('No messages yet.'));
                      }
                      return ListView.builder(
                        reverse: true,
                        padding: EdgeInsets.all(16.w),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final data = messages[index].data();
                          final senderId = data['senderId'] as String? ?? '';
                          return _buildMessageBubble(
                            isMe: senderId == uid,
                            message: data['text'] as String? ?? '',
                          );
                        },
                      );
                    },
                  ),
                ),
                _buildMessageInput(uid, chatId),
              ],
            ),
    );
  }

  Widget _buildMessageBubble({required bool isMe, required String message}) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 12.h,
          left: isMe ? 64.w : 0,
          right: isMe ? 0 : 64.w,
        ),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          message,
          style: TextStyle(
            color: isMe ? Colors.white : AppColors.textPrimary,
            fontSize: 15.sp,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInput(String uid, String chatId) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  fillColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 10.h,
                  ),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            CircleAvatar(
              backgroundColor: AppColors.primary,
              child: IconButton(
                onPressed: () => _sendMessage(uid, chatId),
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage(String uid, String chatId) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    final firestore = FirebaseFirestore.instance;
    final currentUser = FirebaseAuth.instance.currentUser;
    final senderName = currentUser?.displayName?.trim().isNotEmpty == true
        ? currentUser!.displayName!
        : currentUser?.email ?? 'Petso user';
    final now = FieldValue.serverTimestamp();
    final senderChatRef = firestore
        .collection('users')
        .doc(uid)
        .collection('chats')
        .doc(chatId);
    final recipientChatRef = firestore
        .collection('users')
        .doc(chatId)
        .collection('chats')
        .doc(uid);
    final message = {'text': text, 'senderId': uid, 'createdAt': now};

    final senderSnapshot = await senderChatRef.get();
    final senderChatData = senderSnapshot.data() ?? const <String, dynamic>{};
    final batch = firestore.batch();
    batch.set(senderChatRef.collection('messages').doc(), message);
    batch.set(recipientChatRef.collection('messages').doc(), message);
    batch.set(senderChatRef, {
      'lastMessage': text,
      'updatedAt': now,
    }, SetOptions(merge: true));
    batch.set(recipientChatRef, {
      'title': senderName,
      'partnerName': uid,
      'petId': senderChatData['petId'],
      'petName': senderChatData['petName'],
      'petImageUrl': senderChatData['petImageUrl'] ?? '',
      'lastMessage': text,
      'updatedAt': now,
    }, SetOptions(merge: true));
    await batch.commit();

    await NotificationService.instance.queueUserNotification(
      recipientId: chatId,
      title: 'New message',
      body: '$senderName: $text',
      type: 'chat_message',
      data: {
        'chatId': uid,
        'senderId': uid,
        'petId': senderChatData['petId'] ?? '',
      },
    );
  }
}
