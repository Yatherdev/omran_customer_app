import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Circular initials avatar. 38 by default, 30 when small.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.initial, this.small = false});

  final String initial;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 30.0 : 38.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.chip,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: AppType.family,
            fontSize: small ? 12 : 14,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}
