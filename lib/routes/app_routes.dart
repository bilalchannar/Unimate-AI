import 'package:go_router/go_router.dart';

import '../views/dashboard_screen.dart';
import '../views/login_screen.dart';
import '../views/profile_setup_screen.dart';
import '../views/signup_screen.dart';
import '../views/splash_screen.dart';

class AppRoutes {
  static const login = '/login';
  static const signup = '/signup';
  static const dashboard = '/dashboard';
  static const profileSetup = '/profile-setup';
  static const classTimetable = '/classes';
  static const assignmentManager = '/assignments';
  static const aiStudyPlan = '/study-plan';

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: signup,
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: dashboard,
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: profileSetup,
        name: 'profileSetup',
        builder: (context, state) => ProfileSetupScreen(
          isEditing: state.uri.queryParameters['edit'] == 'true',
        ),
      ),
    ],
  );
}
