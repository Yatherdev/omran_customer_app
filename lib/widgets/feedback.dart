import 'package:flutter/material.dart';

import '../core/app_failure.dart';
import '../core/kit/app_icons.dart';
import 'app_button.dart';
import '../core/theme/theme.dart';

/// Empty state with icon, optional message and action.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.iconPaths,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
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
            if (iconPaths != null)
              AppIcon(iconPaths!, size: 48, color: AppColors.oak400)
            else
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

/// Error state with retry. Pass a [failure] when the screen has one: its
/// message is shown, and its short code goes under it for support. A failure
/// that cannot be retried shows no button.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    this.title = 'حصلت مشكلة',
    this.message,
    this.onRetry,
    this.failure,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final AppFailure? failure;

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final body = message ?? f?.message ?? 'جرّب تاني كمان شوية';
    final code = f?.code ?? '';
    final canRetry = onRetry != null && (f?.retryable ?? true);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              (f?.isOffline ?? false)
                  ? Icons.wifi_off_outlined
                  : Icons.cloud_off_outlined,
              size: 48,
              color: AppColors.oak400,
            ),
            const SizedBox(height: AppSpace.x3),
            Text(title, style: AppText.of(context).section, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.x2),
            Text(body, style: AppText.of(context).body, textAlign: TextAlign.center),
            if (code.isNotEmpty) ...[
              const SizedBox(height: AppSpace.x2),
              Text(
                'كود: $code',
                textAlign: TextAlign.center,
                style: AppText.of(context).tiny.copyWith(color: AppColors.faint),
              ),
            ],
            if (canRetry) ...[
              const SizedBox(height: AppSpace.x4),
              AppButton(
                label: 'جرّب تاني',
                onPressed: onRetry,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading state: a spinner in the middle of the screen.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            if (label != null) ...[
              const SizedBox(height: AppSpace.x3),
              Text(
                label!,
                textAlign: TextAlign.center,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small failure inside a card: the screen still has working content.
class AppInlineError extends StatelessWidget {
  const AppInlineError({super.key, required this.failure, this.onRetry});

  final AppFailure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x3,
        vertical: AppSpace.x3,
      ),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(AppRadius.banner),
        border: Border.all(color: AppColors.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            failure.isOffline ? Icons.wifi_off_outlined : Icons.error_outline,
            size: 18,
            color: AppColors.danger,
          ),
          const SizedBox(width: AppSpace.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  failure.message,
                  style: AppText.of(context).caption.copyWith(color: AppColors.danger),
                ),
                if (failure.code.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'كود: ${failure.code}',
                      style: AppText.of(context).tiny.copyWith(color: AppColors.danger),
                    ),
                  ),
              ],
            ),
          ),
          if (onRetry != null && failure.retryable)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.x2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'جرّب تاني',
                style: AppText.of(context).bodyMedium.copyWith(color: AppColors.danger),
              ),
            ),
        ],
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
