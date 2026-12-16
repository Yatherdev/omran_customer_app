import 'package:flutter/material.dart';
import '../presentation/features/request/order_steps.dart';
import 'app_header.dart';
import 'app_step_bar.dart';
import '../core/theme/theme.dart';

/// الإطار اللي كل شاشة في الرحلة بتستخدمه: هيدر، شريط الأوض، شريط الخطوات،
/// محتوى بيسكرول، فوتر ثابت. كل شاشة بتوصف المحتوى بس.
class AppFlowScaffold extends StatelessWidget {
  const AppFlowScaffold({
    super.key,
    required this.title,
    required this.steps,
    required this.step,
    required this.body,
    this.rooms,
    this.actionLabel,
    this.onAction,
    this.onBack,
    this.primary,
    this.secondary,
    this.banner,
    this.busy = false,
    this.showProgress = true,
  });

  final String title;

  /// خطوات الشريط اللي تحت.
  final OrderSteps steps;

  /// رقم الخطوة الحالية في [steps]، يبدأ من ١.
  final int step;

  /// موقع الأوضة. null في طلب القسم الواحد، فمافيش شريط أوض.
  final RoomProgress? rooms;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: title,
              subtitle: showProgress ? steps.subtitle(step) : null,
              roomLabel: rooms?.line,
              actionLabel: actionLabel,
              onAction: onAction,
              onBack: onBack,
            ),
            if (showProgress && rooms != null)
              AppRoomsBar(current: rooms!.index, total: rooms!.total),
            if (showProgress)
              AppProgressSteps(steps: steps, current: step),
            if (banner != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenPadding,
                  0,
                  AppSpace.screenPadding,
                  AppSpace.blockGap,
                ),
                child: banner,
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenPadding,
                  AppSpace.x2,
                  AppSpace.screenPadding,
                  AppSpace.x6,
                ),
                children: [body],
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.screenPadding),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.primary,
                  backgroundColor: AppColors.stepTrack,
                ),
              ),
            if (primary != null || secondary != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenPadding,
                  AppSpace.x2,
                  AppSpace.screenPadding,
                  AppSpace.x4,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (primary != null) primary!,
                    if (primary != null && secondary != null)
                      const SizedBox(height: AppSpace.blockGap),
                    if (secondary != null) secondary!,
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
