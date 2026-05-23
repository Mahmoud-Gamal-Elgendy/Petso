import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';

class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search_rounded)),
        ],
      ),
      body: uid == null
          ? const _EmptyMessages(message: 'Login is required to view messages.')
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('chats')
                  .orderBy('updatedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _EmptyMessages(message: snapshot.error.toString());
                }
                final chats = snapshot.data?.docs ?? [];
                if (chats.isEmpty) {
                  return const _EmptyMessages(
                    message:
                        'No conversations yet. Start from an adoption request or shelter contact.',
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  itemCount: chats.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, indent: 88),
                  itemBuilder: (context, index) {
                    final doc = chats[index];
                    final data = doc.data();
                    final title = data['title'] as String? ?? 'Conversation';
                    final lastMessage = data['lastMessage'] as String? ?? '';
                    final updatedAt = data['updatedAt'];

                    return ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 8.h,
                      ),
                      leading: CircleAvatar(
                        radius: 28.r,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Icon(
                          Icons.person,
                          color: AppColors.primary,
                          size: 28.w,
                        ),
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            _formatTime(updatedAt),
                            style: TextStyle(
                              color: AppColors.textDisabled,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      onTap: () => context.push('/chat-detail/${doc.id}'),
                    );
                  },
                );
              },
            ),
    );
  }

  String _formatTime(dynamic value) {
    final date = value is Timestamp ? value.toDate() : null;
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _EmptyMessages extends StatelessWidget {
  final String message;

  const _EmptyMessages({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
