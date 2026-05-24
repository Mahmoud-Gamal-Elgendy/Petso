import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:petso/firebase_options.dart';
import 'package:petso/src/core/notifications/notification_service.dart';
import 'package:petso/src/core/theme/app_theme.dart';
import 'package:petso/src/core/theme/theme_cubit.dart';
import 'package:petso/src/core/utils/app_router.dart';
import 'package:petso/src/core/utils/cache_helper.dart';
import 'package:petso/src/core/dependency_injection.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/care/presentation/cubit/care_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Cache Helper
  await CacheHelper.init();

  // Initialize Dependency Injection
  await initDependencies();

  // Initialize push notifications
  await NotificationService.instance.init();

  runApp(const PetsoApp());
}

class PetsoApp extends StatelessWidget {
  const PetsoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812), // standard mobile design size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>(
              create: (context) => sl<AuthCubit>()..checkAuth(),
            ),
            BlocProvider<ThemeCubit>(create: (context) => ThemeCubit()),
            BlocProvider<CareCubit>(create: (context) => sl<CareCubit>()),
          ],
          child: BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) => current is AuthAuthenticated,
            listener: (context, state) {
              if (state is AuthAuthenticated) {
                NotificationService.instance.saveUserToken(state.user.uid);
              }
            },
            child: BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, themeMode) {
                return MaterialApp.router(
                  title: 'Petso - Smart Pet Care',
                  debugShowCheckedModeBanner: false,

                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,
                  routerConfig: appRouter,
                );
              },
            ),
          ),
        );
      },
    );
  }
}
