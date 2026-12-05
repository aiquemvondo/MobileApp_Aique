import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/users/providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'app_logo.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String? username;
  final List<Widget>? actions;

  const AppHeader({super.key, this.username, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return AppBar(
      backgroundColor: AppColors.surface,
      title: const Row(
        children: [
          AppLogo(size: 32, showName: false),
          SizedBox(width: 8),
          Text(
            'GotYouCovered',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        if (authProvider.isAuthenticated)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                authProvider.username,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ...?actions,
      ],
    );
  }
}
