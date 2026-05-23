import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String email;
  final String name;
  final String? profilePic;
  final String? phoneNumber;
  final String? address;
  final String role; // 'adopter', 'shelter', 'lister'
  final bool isVerified;
  final String? verificationBadge;
  final double rating;

  const UserEntity({
    required this.uid,
    required this.email,
    required this.name,
    this.role = 'adopter',
    this.isVerified = false,
    this.rating = 0.0,
    this.profilePic,
    this.phoneNumber,
    this.address,
    this.verificationBadge,
  });

  @override
  List<Object?> get props => [
    uid,
    email,
    name,
    profilePic,
    phoneNumber,
    address,
    role,
    isVerified,
    verificationBadge,
    rating,
  ];

  UserEntity copyWith({
    String? uid,
    String? email,
    String? name,
    String? profilePic,
    String? phoneNumber,
    String? address,
    String? role,
    bool? isVerified,
    String? verificationBadge,
    double? rating,
  }) {
    return UserEntity(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      profilePic: profilePic ?? this.profilePic,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      verificationBadge: verificationBadge ?? this.verificationBadge,
      rating: rating ?? this.rating,
    );
  }
}
