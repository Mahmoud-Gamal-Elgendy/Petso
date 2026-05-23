import 'package:equatable/equatable.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';

sealed class CareState extends Equatable {
  const CareState();

  @override
  List<Object?> get props => [];
}

class CareInitial extends CareState {
  const CareInitial();
}

class CareLoading extends CareState {
  const CareLoading();
}

class CareLoaded extends CareState {
  final List<CarePlan> plans;
  final List<PetCareProfile> adoptionPets;

  const CareLoaded({required this.plans, required this.adoptionPets});

  @override
  List<Object?> get props => [plans, adoptionPets];
}

class CareEmpty extends CareState {
  const CareEmpty();
}

class CareError extends CareState {
  final String message;

  const CareError(this.message);

  @override
  List<Object?> get props => [message];
}
