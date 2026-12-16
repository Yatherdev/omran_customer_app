import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import 'app_button.dart';
import '../core/theme/theme.dart';

/// Empty and error states. Same layout, different tone.
/// `AppErrorState` is the retryable one; `AppEmptyState` has no retry by default.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.iconPaths,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;

  /// SVG path set from `OmranIcons`. Takes precedence over [icon] when set.
  final String? iconPaths;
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
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.chip, shape: BoxShape.circle),
              child: iconPaths != null
                  ? AppIcon(iconPaths!, size: 24, color: AppColors.ink2)
                  : Icon(icon, size: 24, color: AppColors.ink2),
            ),
            const SizedBox(height: AppSpace.x3),
            Text(title, style: AppType.of(context).bodyStrong, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.x1),
            Text(
              message,
              style: AppType.of(context).caption.copyWith(color: AppColors.ink2),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpace.x4),
              SizedBox(
                width: 180,
                child: AppButton(label: actionLabel!, onPressed: onAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({super.key, required this.title, required this.onRetry, this.message});

  final String title;
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      title: title,
      message: message ?? 'جرّب تاني بعد شوية',
      icon: Icons.cloud_off_outlined,
      actionLabel: 'جرّب تاني',
      onAction: onRetry,
    );
  }
}
