// مجموعة الحالات الموحدة: تحميل، مفيش بيانات، فشل تحميل، مفيش نت.
//
// كل شاشة بتستخدم الأربعة دول بدل ما كل واحدة تعمل حالتها بنفسها، فالشكل
// واحد في التطبيق كله وبيتبع نفس التوكنز الموجودة (AppColors/AppType/
// AppSpace/AppRadius) ونفس زرار AppButton.
//
// مفيش أي نص أو لون جديد هنا غير اللي في التصميم: نفس دواير الأيقونات
// ونفس مقاسات الخط ونفس زر «جرّب تاني».
import 'package:flutter/material.dart';

import '../../core/app_failure.dart';
import '../../core/kit/app_icons.dart';
import '../../widgets/app_button.dart';
import '../../core/theme/theme.dart';

/// الحالة اللي شاشة بتعرضها دلوقتي.
enum AppViewState { loading, empty, error, offline }

/// ويدجت واحد بيختار الحالة المناسبة من [AppViewState].
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.state,
    this.failure,
    this.title,
    this.message,
    this.emptyTitle = 'مفيش بيانات',
    this.emptyMessage,
    this.icon,
    this.onRetry,
    this.actionLabel,
    this.onAction,
    this.fontFamily,
  });

  final AppViewState state;
  final AppFailure? failure;
  final String? title;
  final String? message;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData? icon;
  final VoidCallback? onRetry;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case AppViewState.loading:
        return AppLoadingView(fontFamily: fontFamily);
      case AppViewState.offline:
        return AppOfflineView(onRetry: onRetry, fontFamily: fontFamily);
      case AppViewState.error:
        return AppErrorView(
          failure: failure,
          title: title,
          message: message,
          onRetry: onRetry,
          fontFamily: fontFamily,
        );
      case AppViewState.empty:
        return AppEmptyView(
          title: title ?? emptyTitle,
          message: message ?? emptyMessage,
          icon: icon ?? Icons.inbox_outlined,
          actionLabel: actionLabel,
          onAction: onAction,
          fontFamily: fontFamily,
        );
    }
  }
}

/// حالة التحميل: سبينر في نص الشاشة + سطر اختياري.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.label, this.fontFamily});

  final String? label;
  final String? fontFamily;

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
                style: AppType.of(context).caption.copyWith(
                  color: AppColors.ink2,
                  fontFamily: fontFamily,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// مفيش بيانات: أيقونة في دايرة + عنوان + سطر توضيحي + زرار اختياري.
class AppEmptyView extends StatelessWidget {
  const AppEmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.iconPaths,
    this.actionLabel,
    this.onAction,
    this.fontFamily,
  });

  final String title;
  final String? message;
  final IconData icon;

  /// مسار أيقونة من OmranIcons. بياخد الأولوية على [icon].
  final String? iconPaths;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? fontFamily;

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
              decoration: const BoxDecoration(
                color: AppColors.chip,
                shape: BoxShape.circle,
              ),
              child: iconPaths != null
                  ? AppIcon(iconPaths!, size: 24, color: AppColors.ink2)
                  : Icon(icon, size: 24, color: AppColors.ink2),
            ),
            const SizedBox(height: AppSpace.x3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppType.of(context).bodyStrong.copyWith(fontFamily: fontFamily),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpace.x1),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppType.of(context).caption.copyWith(
                  color: AppColors.ink2,
                  fontFamily: fontFamily,
                ),
              ),
            ],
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

/// فشل تحميل: رسالة عربية من [AppFailure] + الكود المختصر + «جرّب تاني».
///
/// لو مفيش [failure] بنستخدم عنوان ورسالة يدويين (للشاشات اللي عندها رسالة
/// خاصة بالفعل، زي «مش قادرين نحمّل طلباتك»)، والنص القديم بيفضل زي ما هو.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    this.failure,
    this.title,
    this.message,
    this.onRetry,
    this.retryLabel = 'جرّب تاني',
    this.showCode = true,
    this.fontFamily,
  });

  final AppFailure? failure;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool showCode;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final offline = f?.isOffline ?? false;
    final head = title ?? 'حصلت مشكلة';
    final body = message ?? f?.message ?? 'جرّب تاني بعد شوية';
    final code = showCode ? (f?.code ?? '') : '';
    final canRetry = onRetry != null && (f?.retryable ?? true);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.chip,
                shape: BoxShape.circle,
              ),
              child: Icon(
                offline ? Icons.wifi_off_outlined : Icons.cloud_off_outlined,
                size: 24,
                color: AppColors.ink2,
              ),
            ),
            const SizedBox(height: AppSpace.x3),
            Text(
              head,
              textAlign: TextAlign.center,
              style: AppType.of(context).bodyStrong.copyWith(fontFamily: fontFamily),
            ),
            const SizedBox(height: AppSpace.x1),
            Text(
              body,
              textAlign: TextAlign.center,
              style: AppType.of(context).caption.copyWith(
                color: AppColors.ink2,
                fontFamily: fontFamily,
              ),
            ),
            if (code.isNotEmpty) ...[
              const SizedBox(height: AppSpace.x2),
              Text(
                'كود: $code',
                textAlign: TextAlign.center,
                style: AppType.of(context).tiny.copyWith(
                  color: AppColors.ink3,
                  fontFamily: fontFamily,
                ),
              ),
            ],
            if (canRetry) ...[
              const SizedBox(height: AppSpace.x4),
              SizedBox(
                width: 180,
                child: AppButton(label: retryLabel, onPressed: onRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// مفيش نت: رسالة صريحة + «جرّب تاني».
class AppOfflineView extends StatelessWidget {
  const AppOfflineView({super.key, this.onRetry, this.fontFamily});

  final VoidCallback? onRetry;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    return AppErrorView(
      title: 'مفيش اتصال بالإنترنت',
      message: 'اتأكد من الشبكة وجرّب تاني. أي حاجة محفوظة عندنا هتفضل زي ما هي.',
      onRetry: onRetry,
      showCode: false,
      fontFamily: fontFamily,
    );
  }
}

/// فشل صغير جوه كارت (مش شاشة كاملة): سطر + «جرّب تاني».
///
/// بيستخدم في الأماكن اللي الشاشة فيها محتوى تاني شغال، زي الرئيسية لما
/// تحميل الطلبات يفشل: الباقي بيفضل ظاهر والكارت ده بيقول الحقيقة.
class AppInlineError extends StatelessWidget {
  const AppInlineError({
    super.key,
    required this.failure,
    this.onRetry,
    this.fontFamily,
  });

  final AppFailure failure;
  final VoidCallback? onRetry;
  final String? fontFamily;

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
                  style: AppType.of(context).caption.copyWith(
                    color: AppColors.danger,
                    fontFamily: fontFamily,
                  ),
                ),
                if (failure.code.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'كود: ${failure.code}',
                      style: AppType.of(context).tiny.copyWith(
                        color: AppColors.danger,
                        fontFamily: fontFamily,
                      ),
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
                style: AppType.of(context).label.copyWith(
                  color: AppColors.danger,
                  fontFamily: fontFamily,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
