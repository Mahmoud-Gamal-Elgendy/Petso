import 'package:equatable/equatable.dart';

class MessageEntity extends Equatable {
  final String id;
  final String senderId;
  final String receiverId;
  final String message;
  final DateTime timestamp;
  final String type; // 'text', 'image', 'pet_card'
  final String? petId;

  const MessageEntity({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.timestamp,
    this.type = 'text',
    this.petId,
  });

  @override
  List<Object?> get props => [
    id,
    senderId,
    receiverId,
    message,
    timestamp,
    type,
    petId,
  ];
}
