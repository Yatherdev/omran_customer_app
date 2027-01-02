import 'package:flutter/material.dart';

import '../core/app_failure.dart';
import '../core/broken_view_strings.dart';
import '../l10n/app_localizations.dart';
import 'app_icons.dart';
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
              AppIcon(iconPaths!, size: AppIconSize.display, color: AppColors.oak400)
            else
              Icon(icon, size: AppIconSize.display, color: AppColors.oak400),
            const SizedBox(height: AppSpace.x3),
            Text(
              title,
              style: AppText.of(
                context,
              ).sectionTitle.copyWith(color: AppColors.heading),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpace.x2),
              Text(
                message!,
                style: AppText.of(context).body.copyWith(color: AppColors.body),
                textAlign: TextAlign.center,
              ),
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
    this.title,
    this.message,
    this.onRetry,
    this.failure,
  });

  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final AppFailure? failure;

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final l10n = AppLocalizations.of(context);
    final rtl = l10n.localeName != 'en';
    final title =
        this.title ??
        BrokenViewStrings.pick(
          rtl,
          BrokenViewStrings.problemTitleAr,
          BrokenViewStrings.problemTitleEn,
        );
    final body =
        message ??
        f?.message ??
        BrokenViewStrings.pick(
          rtl,
          BrokenViewStrings.retryLaterAr,
          BrokenViewStrings.retryLaterEn,
        );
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
              size: AppIconSize.display,
              color: AppColors.oak400,
            ),
            const SizedBox(height: AppSpace.x3),
            Text(
              title,
              style: AppText.of(
                context,
              ).sectionTitle.copyWith(color: AppColors.heading),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              body,
              style: AppText.of(context).body.copyWith(color: AppColors.body),
              textAlign: TextAlign.center,
            ),
            // الكود المختصر بيتعرض صغير تحت الرسالة: العميل بيقولّه للدعم،
            // والدعم بيلاقي بيه الخطأ في السجل من غير ما يسأل عن الشاشة.
            if (f != null && f.code.isNotEmpty) ...[
              const SizedBox(height: AppSpace.x1),
              Text(
                f.code,
                textAlign: TextAlign.center,
                style: AppText.of(context).caption.copyWith(
                  color: AppColors.quietText,
                  fontFamily: AppText.sans,
                ),
              ),
            ],
            if (canRetry) ...[
              const SizedBox(height: AppSpace.x4),
              AppButton(label: l10n.retry, onPressed: onRetry, expand: false),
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
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.muted),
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
            size: AppIconSize.base,
            color: AppColors.danger,
          ),
          const SizedBox(width: AppSpace.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  failure.message,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.danger),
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
                AppLocalizations.of(context).retry,
                style: AppText.of(context).body
                    .copyWith(color: AppColors.body)
                    .copyWith(color: AppColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}
