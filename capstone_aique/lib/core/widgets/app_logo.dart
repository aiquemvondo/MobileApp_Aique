import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showName;

  const AppLogo({super.key, this.size = 80, this.showName = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                'G',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Positioned(
                top: size * 0.10,
                right: size * 0.10,
                child: Container(
                  width: size * 0.22,
                  height: size * 0.22,
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check,
                    size: size * 0.16,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showName) ...[
          const SizedBox(height: 12),
          const Text(
            'GotYouCovered',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ],
    );
  }
}
