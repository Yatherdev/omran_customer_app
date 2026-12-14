import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Grey placeholder block used while a screen loads.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({super.key, this.height = 16, this.width, this.radius = AppRadius.banner});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.skeleton,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border2),
      ),
    );
  }
}

/// A few skeleton rows, for a list that is still loading.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        rows,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
          child: const AppSkeleton(height: 56, radius: AppRadius.card),
        ),
      ),
    );
  }
}
