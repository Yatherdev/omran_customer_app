import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'buttons.dart';

/// Empty state with icon, title, optional message and action.
class OmranEmptyState extends StatelessWidget {
  const OmranEmptyState({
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
        padding: const EdgeInsets.all(OmranSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: OmranColors.oak400),
            const SizedBox(height: OmranSpace.x3),
            Text(title, style: OmranText.section, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: OmranSpace.x2),
              Text(
                message!,
                style: OmranText.body,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: OmranSpace.x4),
              OmranButton(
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
class OmranErrorState extends StatelessWidget {
  const OmranErrorState({
    super.key,
    this.title = 'حصلت مشكلة',
    this.message = 'جرب تاني كمان شوية',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return OmranEmptyState(
      title: title,
      message: message,
      icon: Icons.cloud_off_outlined,
      actionLabel: onRetry == null ? null : 'إعادة المحاولة',
      onAction: onRetry,
    );
  }
}

/// Skeleton block for loading lists.
class OmranSkeleton extends StatelessWidget {
  const OmranSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = OmranRadius.tile,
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
        color: OmranColors.oak200,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Offline banner shown at the top when the device is offline.
class OmranOfflineBanner extends StatelessWidget {
  const OmranOfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: OmranColors.orangeChipBg,
      padding: const EdgeInsets.symmetric(
        horizontal: OmranSpace.x4,
        vertical: OmranSpace.x2,
      ),
      child: Text(
        'مفيش اتصال بالإنترنت. هنعرض آخر بيانات محفوظة.',
        style: OmranText.caption.copyWith(color: OmranColors.orangeChipText),
        textAlign: TextAlign.center,
      ),
    );
  }
}
