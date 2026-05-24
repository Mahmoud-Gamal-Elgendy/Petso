import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:petso/src/features/care/data/care_remote_data_source.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';
import 'package:petso/src/features/care/presentation/cubit/care_state.dart';

class CareCubit extends Cubit<CareState> {
  final CareRemoteDataSource remoteDataSource;

  CareCubit({required this.remoteDataSource}) : super(const CareInitial());

  Future<void> loadCare(String uid) async {
    emit(const CareLoading());
    try {
      final snapshot = await remoteDataSource.loadCareData(uid);
      emit(
        CareLoaded(
          plans: snapshot.plans,
          adoptionPets: snapshot.adoptionPets,
          favoritePets: snapshot.favoritePets,
          favoritePetIds: snapshot.favoritePetIds,
          applicationStatuses: snapshot.applicationStatuses,
        ),
      );
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> createPet({
    required String uid,
    required PetCareProfile pet,
    File? imageFile,
    File? videoFile,
  }) async {
    emit(const CareLoading());
    try {
      await remoteDataSource.createPet(
        uid: uid,
        pet: pet,
        imageFile: imageFile,
        videoFile: videoFile,
      );
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> createReminder({
    required String uid,
    required CareReminder reminder,
  }) async {
    try {
      await remoteDataSource.createReminder(uid: uid, reminder: reminder);
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> toggleFavoritePet({
    required String uid,
    required PetCareProfile pet,
    required bool isFavorite,
  }) async {
    try {
      await remoteDataSource.toggleFavoritePet(
        uid: uid,
        pet: pet,
        isFavorite: isFavorite,
      );
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<String?> submitAdoptionApplication({
    required String uid,
    required PetCareProfile pet,
    required String applicantName,
  }) async {
    try {
      await remoteDataSource.submitAdoptionApplication(
        uid: uid,
        pet: pet,
        applicantName: applicantName,
      );
      await loadCare(uid);
      return pet.ownerId.isNotEmpty ? pet.ownerId : null;
    } catch (error) {
      emit(CareError(_friendlyError(error)));
      return null;
    }
  }

  Future<void> completeReminder({
    required String uid,
    required String reminderId,
  }) async {
    try {
      await remoteDataSource.completeReminder(uid: uid, reminderId: reminderId);
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> logActivity({
    required String uid,
    required String petId,
    required CareReminderType type,
    required String label,
    required int intensity,
  }) async {
    try {
      await remoteDataSource.logActivity(
        uid: uid,
        petId: petId,
        type: type,
        label: label,
        intensity: intensity,
      );
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> deletePet({required String uid, required String petId}) async {
    emit(const CareLoading());
    try {
      await remoteDataSource.deletePet(uid: uid, petId: petId);
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> deleteAdoptionApplication({
    required String uid,
    required String petId,
    required String applicantId,
  }) async {
    emit(const CareLoading());
    try {
      await remoteDataSource.deleteAdoptionApplication(
        uid: uid,
        petId: petId,
        applicantId: applicantId,
      );
      await loadCare(uid);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  Future<void> updateApplicationStatus({
    required String ownerId,
    required String petId,
    required String applicantId,
    required String status,
  }) async {
    try {
      await remoteDataSource.updateApplicationStatus(
        ownerId: ownerId,
        petId: petId,
        applicantId: applicantId,
        status: status,
      );
      await loadCare(ownerId);
    } catch (error) {
      emit(CareError(_friendlyError(error)));
    }
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');
    if (message.contains('permission-denied')) {
      return 'You do not have permission to access this care data.';
    }
    if (message.contains('unavailable')) {
      return 'Care data is temporarily unavailable. Please try again.';
    }
    return message;
  }
}
