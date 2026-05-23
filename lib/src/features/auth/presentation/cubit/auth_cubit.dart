import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/signup_usecase.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final SignUpUseCase signUpUseCase;
  final LoginUseCase loginUseCase;
  final AuthRepository authRepository;

  AuthCubit({
    required this.signUpUseCase,
    required this.loginUseCase,
    required this.authRepository,
  }) : super(AuthInitial());

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    final result = await loginUseCase(
      LoginParams(email: email, password: password),
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> signUp(String name, String email, String password) async {
    emit(AuthLoading());
    final result = await signUpUseCase(
      SignUpParams(name: name, email: email, password: password),
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> checkAuth() async {
    final result = await authRepository.getCurrentUser();
    result.fold((failure) => emit(AuthUnauthenticated()), (user) {
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthUnauthenticated());
      }
    });
  }

  Future<void> logout() async {
    await authRepository.logout();
    emit(AuthUnauthenticated());
  }

  /// Uploads [imageFile] as the profile picture for the current user.
  /// On success, emits [AuthAuthenticated] with the updated [profilePic] URL
  /// so the UI rebuilds immediately without a full reload.
  Future<String?> updateProfilePic({
    required String uid,
    required File imageFile,
  }) async {
    final currentState = state;
    final result = await authRepository.updateProfilePic(
      uid: uid,
      imageFile: imageFile,
    );
    return result.fold(
      (failure) => null,
      (url) {
        if (currentState is AuthAuthenticated) {
          emit(AuthAuthenticated(currentState.user.copyWith(profilePic: url)));
        }
        return url;
      },
    );
  }
}
