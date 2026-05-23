import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/message_entity.dart';

abstract class ChatRepository {
  Stream<List<MessageEntity>> getMessages(String chatPartnerId);
  Future<Either<Failure, void>> sendMessage({
    required String receiverId,
    required String message,
    String type = 'text',
    String? petId,
  });
}
