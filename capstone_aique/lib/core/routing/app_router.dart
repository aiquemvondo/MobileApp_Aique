import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/users/providers/auth_provider.dart';
import '../../features/users/screens/login_screen.dart';
import '../../features/users/screens/register_screen.dart';
import '../../features/users/screens/forgot_password_screen.dart';

import '../../features/reminders/screens/reminder_list_screen.dart';
import '../../features/photos/screens/photo_screen.dart';

import '../widgets/temporary_screen.dart';
import '../../features/maps/screens/map_screen.dart';

class AppRouter {
  AppRouter._();

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/login',
      refreshListenable: authProvider,

      redirect: (context, state) {
        final path = state.uri.path;

        if (!authProvider.isInitialized) {
          return path == '/loading' ? null : '/loading';
        }

        final isAuthenticated = authProvider.isAuthenticated;

        final isPublicRoute =
            path == '/login' ||
            path == '/register' ||
            path == '/forgot-password';

        if (path == '/loading') {
          return isAuthenticated ? '/home' : '/login';
        }

        if (!isAuthenticated && !isPublicRoute) {
          return '/login';
        }

        if (isAuthenticated && isPublicRoute) {
          return '/home';
        }

        return null;
      },

      routes: [
        GoRoute(
          path: '/loading',
          builder: (context, state) =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const ReminderListScreen(),
        ),
        GoRoute(
          path: '/reminders',
          builder: (context, state) => const ReminderListScreen(),
        ),
        GoRoute(path: '/maps', builder: (context, state) => const MapScreen()),
        GoRoute(
          path: '/photos',
          builder: (context, state) => const PhotoScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) =>
              const TemporaryScreen(title: 'My profile'),
        ),
      ],
    );
  }
}
