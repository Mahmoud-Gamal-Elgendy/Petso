import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petso/src/features/home/domain/entities/pet_entity.dart';

class PetModel extends PetEntity {
  const PetModel({
    required super.id,
    required super.name,
    required super.category,
    required super.breed,
    required super.age,
    required super.gender,
    required super.description,
    required super.images,
    required super.videos,
    required super.healthTags,
    required super.personalityTags,
    required super.ownerId,
    required super.createdAt,
    super.status,
    super.latitude,
    super.longitude,
  });

  factory PetModel.fromJson(Map<String, dynamic> json, String id) {
    return PetModel(
      id: id,
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      breed: json['breed'] ?? '',
      age: json['age'] ?? '',
      gender: json['gender'] ?? '',
      description: json['description'] ?? '',
      images: List<String>.from(json['images'] ?? []),
      videos: List<String>.from(json['videos'] ?? []),
      healthTags: List<String>.from(json['healthTags'] ?? []),
      personalityTags: List<String>.from(json['personalityTags'] ?? []),
      ownerId: json['ownerId'] ?? '',
      status: json['status'] ?? 'available',
      createdAt: _dateFromJson(json['createdAt']),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'breed': breed,
      'age': age,
      'gender': gender,
      'description': description,
      'images': images,
      'videos': videos,
      'healthTags': healthTags,
      'personalityTags': personalityTags,
      'ownerId': ownerId,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  static DateTime _dateFromJson(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
