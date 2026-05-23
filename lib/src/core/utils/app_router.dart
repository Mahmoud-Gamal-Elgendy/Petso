import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/auth/presentation/pages/login_page.dart';
import 'package:petso/src/features/auth/presentation/pages/signup_page.dart';
import 'package:petso/src/features/home/presentation/pages/home_page.dart';
import 'package:petso/src/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:petso/src/features/chat/presentation/pages/chat_page.dart';
import 'package:petso/src/features/home/presentation/pages/add_pet_page.dart';
import 'package:petso/src/features/adoption/presentation/pages/adoption_tracker_page.dart';
import 'package:petso/src/features/support/presentation/pages/vet_reminders_page.dart';
import 'package:petso/src/features/community/presentation/pages/lost_and_found_page.dart';
import 'package:petso/src/features/splash/presentation/pages/splash_screen.dart';
import 'package:petso/src/core/utils/cache_helper.dart';
import 'package:petso/src/features/home/presentation/pages/main_wrapper.dart';
import 'package:petso/src/features/home/presentation/pages/favorites_page.dart';
import 'package:petso/src/features/home/presentation/pages/profile_page.dart';
import 'package:petso/src/features/chat/presentation/pages/chat_list_page.dart';
import 'package:petso/src/features/trust/presentation/pages/verification_page.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(path: '/signup', builder: (context, state) => const SignupPage()),

    // Stateful Shell Route for main sections
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainWrapper(navigationShell: navigationShell);
      },
      branches: [
        // Branch Home
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/', builder: (context, state) => const HomePage()),
          ],
        ),
        // Branch Chat
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/chat',
              builder: (context, state) => const ChatListPage(),
            ),
          ],
        ),
        // Branch Favorites
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/favorites',
              builder: (context, state) => const FavoritesPage(),
            ),
          ],
        ),
        // Branch Profile
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfilePage(),
            ),
          ],
        ),
      ],
    ),

    // New Feature Routes
    GoRoute(
      path: '/chat-detail/:name',
      builder: (context, state) =>
          ChatPage(partnerName: state.pathParameters['name'] ?? 'Friend'),
    ),
    GoRoute(path: '/add-pet', builder: (context, state) => const AddPetPage()),
    GoRoute(
      path: '/applications',
      builder: (context, state) => const AdoptionTrackerPage(),
    ),
    GoRoute(
      path: '/reminders',
      builder: (context, state) => const VetRemindersPage(),
    ),
    GoRoute(
      path: '/lost-found',
      builder: (context, state) => const LostAndFoundPage(),
    ),
    GoRoute(
      path: '/verification',
      builder: (context, state) => const VerificationPage(),
    ),
  ],
  redirect: (context, state) {
    final authState = context.read<AuthCubit>().state;
    final isLoggingIn =
        state.matchedLocation == '/login' || state.matchedLocation == '/signup';
    final isOnboarding = state.matchedLocation == '/onboarding';
    final isSplash = state.matchedLocation == '/splash';

    if (authState is AuthInitial || isSplash) return null;

    // Check if onboarding is done
    final bool onboardingDone = CacheHelper.isOnboardingDone();

    if (!onboardingDone) {
      if (isOnboarding) return null;
      return '/onboarding';
    }

    if (authState is! AuthAuthenticated) {
      if (isLoggingIn) return null;
      return '/login';
    }

    if (isLoggingIn || isOnboarding) {
      // If we are authenticated but on login/signup, we stay there
      // to allow the success dialog to show. The page will handle the navigation.
      if (isLoggingIn) return null;
      return '/';
    }

    return null;
  },
);
