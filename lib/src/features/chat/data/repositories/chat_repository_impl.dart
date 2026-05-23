import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dartz/dartz.dart';
import 'package:petso/src/features/chat/domain/entities/message_entity.dart';
import 'package:petso/src/features/chat/domain/repositories/chat_repository.dart';
import '../../../../core/error/failures.dart';
import '../models/message_model.dart';

class ChatRepositoryImpl implements ChatRepository {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  ChatRepositoryImpl({required this.firestore, required this.auth});

  @override
  Stream<List<MessageEntity>> getMessages(String chatPartnerId) {
    final currentUserId = auth.currentUser!.uid;

    // Using a shared collection for simplicity in this demo, but typically would use subcollections or filtered queries
    return firestore
        .collection('chats')
        .where('senderId', whereIn: [currentUserId, chatPartnerId])
        .where('receiverId', whereIn: [currentUserId, chatPartnerId])
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromJson(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<Either<Failure, void>> sendMessage({
    required String receiverId,
    required String message,
    String type = 'text',
    String? petId,
  }) async {
    try {
      final currentUserId = auth.currentUser!.uid;
      final messageModel = MessageModel(
        id: '', // Firestore will auto-generate if we use .add()
        senderId: currentUserId,
        receiverId: receiverId,
        message: message,
        timestamp: DateTime.now(),
        type: type,
        petId: petId,
      );

      await firestore.collection('chats').add(messageModel.toJson());
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
