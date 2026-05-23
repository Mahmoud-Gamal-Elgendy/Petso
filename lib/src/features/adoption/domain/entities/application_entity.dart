import 'package:equatable/equatable.dart';

class ApplicationEntity extends Equatable {
  final String id;
  final String petId;
  final String petName;
  final String adopterId;
  final String ownerId;
  final String
  status; // 'submitted', 'under_review', 'approved', 'completed', 'rejected'
  final DateTime updatedAt;
  final Map<String, String> answers; // Screening questions & answers

  const ApplicationEntity({
    required this.id,
    required this.petId,
    required this.petName,
    required this.adopterId,
    required this.ownerId,
    required this.status,
    required this.updatedAt,
    required this.answers,
  });

  @override
  List<Object?> get props => [
    id,
    petId,
    petName,
    adopterId,
    ownerId,
    status,
    updatedAt,
    answers,
  ];
}
