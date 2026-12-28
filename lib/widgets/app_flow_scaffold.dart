import 'package:flutter/material.dart';
import '../presentation/features/new_request/order_steps.dart';
import 'app_flow_body.dart';
import 'app_header.dart';
import 'app_step_bar.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

/// الإطار اللي كل شاشة في الرحلة بتستخدمه: هيدر، شريط الأوض، شريط الخطوات،
/// محتوى بيسكرول، فوتر ثابت. كل شاشة بتوصف المحتوى بس.
class AppFlowScaffold extends StatelessWidget {
  const AppFlowScaffold({
    super.key,
    required this.title,
    required this.steps,
    required this.step,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.onBack,
    this.primary,
    this.secondary,
    this.banner,
    this.busy = false,
    this.showProgress = true,
    this.scrollableBody = true,
    this.onRefresh,
  });

  final String title;

  /// خطوات الشريط اللي تحت.
  final OrderSteps steps;

  /// رقم الخطوة الحالية في [steps]، يبدأ من ١.
  final int step;

  final Widget body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onBack;
  final Widget? primary;
  final Widget? secondary;

  /// شريط فوق المحتوى: أوفلاين، خطأ، أو تنبيه.
  final Widget? banner;
  final bool busy;

  /// شريط الأوض وشريط الخطوات وسطر «الخطوة كذا من كذا» في الهيدر.
  /// false في الصفحات اللي مش خطوة في فلو (زي متابعة الطلب).
  final bool showProgress;

  /// false: الجسم بياخد المساحة بنفسه (فيو فيه Expanded).
  final bool scrollableBody;

  /// السحب لتحت لتحديث داتا الشاشة من السيرفر.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: title,
              subtitle: showProgress
                  ? steps.subtitleFor(AppLocalizations.of(context), step)
                  : null,
              actionLabel: actionLabel,
              onAction: onAction,
              onBack: onBack,
            ),
            if (showProgress)
              AppProgressSteps(steps: steps, current: step),
            Expanded(
              child: AppFlowBody(
                scrollable: scrollableBody,
                onRefresh: onRefresh,
                banner: banner,
                busy: busy,
                body: body,
                primary: primary,
                secondary: secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
