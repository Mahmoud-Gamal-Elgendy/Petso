import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/auth/data/datasources/auth_remote_data_source.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/domain/usecases/login_usecase.dart';
import '../features/auth/domain/usecases/signup_usecase.dart';
import '../features/auth/presentation/cubit/auth_cubit.dart';
import '../features/care/data/care_remote_data_source.dart';
import '../features/care/data/smart_care_service.dart';
import '../features/care/presentation/cubit/care_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // External
  sl.registerLazySingleton(() => FirebaseAuth.instance);
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  sl.registerLazySingleton(() => FirebaseStorage.instance);

  // Data Sources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(auth: sl(), firestore: sl(), storage: sl()),
  );
  sl.registerLazySingleton(() => SmartCareService());
  sl.registerLazySingleton(
    () => CareRemoteDataSource(
      firestore: sl(),
      storage: sl(),
      smartCareService: sl(),
    ),
  );

  // Repositories
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl()),
  );

  // UseCases
  sl.registerLazySingleton(() => SignUpUseCase(sl()));
  sl.registerLazySingleton(() => LoginUseCase(sl()));

  // Cubits
  sl.registerFactory(
    () => AuthCubit(
      signUpUseCase: sl(),
      loginUseCase: sl(),
      authRepository: sl(),
    ),
  );
  sl.registerFactory(() => CareCubit(remoteDataSource: sl()));
}
