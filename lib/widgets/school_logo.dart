import 'package:flutter/material.dart';

import '../theme.dart';

/// Shows the school seal (transparent background) from
/// assets/AppIcons/android/mipmap-xxxhdpi/ic_launcher.png, falling back to
/// a themed torch icon if the asset is ever missing.
class SchoolLogo extends StatelessWidget {
  final double size;
  const SchoolLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/AppIcons/android/mipmap-xxxhdpi/ic_launcher.png',
      width: size,
      height: size,
      errorBuilder: (context, error, stack) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: ManaiColors.blue,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.local_fire_department,
          color: ManaiColors.gold,
          size: size * 0.55,
        ),
      ),
    );
  }
}
