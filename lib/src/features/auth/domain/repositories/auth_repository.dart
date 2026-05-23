import 'dart:io';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<Either<Failure, UserEntity?>> getCurrentUser();

  Future<Either<Failure, String>> updateProfilePic({
    required String uid,
    required File imageFile,
  });
}
