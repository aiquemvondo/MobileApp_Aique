import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/users/providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'app_logo.dart';

class AppDrawer extends StatelessWidget {
  final String username;
  final String email;

  const AppDrawer({super.key, required this.username, required this.email});

  void _navigate(BuildContext context, String route) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(route);
  }

  Future<void> _logout(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.logout();

    if (!context.mounted) return;

    if (success) {
      _navigate(context, '/login');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage ?? 'Logout failed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = GoRouterState.of(context).uri.path;
    final authProvider = context.watch<AuthProvider>();

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: AppColors.primary),
              accountName: Text(authProvider.username),
              accountEmail: Text(authProvider.email),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: AppLogo(size: 48, showName: false),
              ),
            ),

            _menuItem(
              context,
              icon: Icons.home_outlined,
              title: 'Home',
              route: '/home',
              currentRoute: currentRoute,
            ),

            _menuItem(
              context,
              icon: Icons.calendar_month_outlined,
              title: 'Reminders',
              route: '/reminders',
              currentRoute: currentRoute,
            ),

            _menuItem(
              context,
              icon: Icons.map_outlined,
              title: 'Maps',
              route: '/maps',
              currentRoute: currentRoute,
            ),

            _menuItem(
              context,
              icon: Icons.camera_alt_outlined,
              title: 'Saved places',
              route: '/photos',
              currentRoute: currentRoute,
            ),

            _menuItem(
              context,
              icon: Icons.person_outline,
              title: 'My profile',
              route: '/profile',
              currentRoute: currentRoute,
            ),

            const Divider(),

            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: const Text(
                'Log out',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: authProvider.isLoading ? null : () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
    required String currentRoute,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: currentRoute == route,
      selectedColor: AppColors.primary,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
      onTap: () => _navigate(context, route),
    );
  }
}
