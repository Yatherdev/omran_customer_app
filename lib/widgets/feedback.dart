import 'package:flutter/material.dart';

import '../widgets/app_button.dart';
import '../core/theme/theme.dart';

/// Empty state with icon, title, optional message and action.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.oak400),
            const SizedBox(height: AppSpace.x3),
            Text(title, style: AppText.of(context).section, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: AppSpace.x2),
              Text(message!, style: AppText.of(context).body, textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpace.x4),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    this.title = 'حصلت مشكلة',
    this.message = 'جرّب تاني كمان شوية',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      title: title,
      message: message,
      icon: Icons.cloud_off_outlined,
      actionLabel: onRetry == null ? null : 'جرّب تاني',
      onAction: onRetry,
    );
  }
}

/// Skeleton block for loading lists.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = AppRadius.tile,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.oak200,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Offline banner shown at the top when the device is offline.
class AppOfflineBanner extends StatelessWidget {
  const AppOfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.orangeChipBg,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: AppSpace.x2,
      ),
      child: Text(
        'مفيش اتصال بالإنترنت. هنعرض آخر بيانات محفوظة.',
        style: AppText.of(context).caption.copyWith(color: AppColors.orangeChipText),
        textAlign: TextAlign.center,
      ),
    );
  }
}
