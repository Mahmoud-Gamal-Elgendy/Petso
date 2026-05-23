import 'package:equatable/equatable.dart';

class PetEntity extends Equatable {
  final String id;
  final String name;
  final String category;
  final String breed;
  final String age;
  final String gender;
  final String description;
  final List<String> images;
  final List<String> videos;
  final List<String> healthTags;
  final List<String> personalityTags;
  final String ownerId;
  final String status; // 'available', 'pending', 'adopted'
  final DateTime createdAt;
  final double? latitude;
  final double? longitude;

  const PetEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.breed,
    required this.age,
    required this.gender,
    required this.description,
    required this.images,
    required this.videos,
    required this.healthTags,
    required this.personalityTags,
    required this.ownerId,
    this.status = 'available',
    required this.createdAt,
    this.latitude,
    this.longitude,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    category,
    breed,
    age,
    gender,
    description,
    images,
    videos,
    healthTags,
    personalityTags,
    ownerId,
    status,
    createdAt,
    latitude,
    longitude,
  ];
}
