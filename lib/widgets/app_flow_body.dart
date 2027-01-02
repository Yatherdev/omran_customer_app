import 'package:flutter/material.dart';
import '../core/theme/theme.dart';
import 'app_refresh.dart';

/// جسم الشاشة جوه الـshell: المحتوى اللي بيسكرول والفوتر.
/// الهيدر والشريطين مش هنا — الـshell هو اللي بيرسمهم وبيقعد ثابت.
class AppFlowBody extends StatelessWidget {
  const AppFlowBody({
    super.key,
    required this.body,
    this.primary,
    this.secondary,
    this.banner,
    this.busy = false,
    this.scrollable = true,
    this.onRefresh,
    this.contentMaxWidth,
    this.footerInset = 0,
  });

  final Widget body;
  final Widget? primary;
  final Widget? secondary;

  /// شريط فوق المحتوى: أوفلاين، خطأ، أو تنبيه.
  final Widget? banner;
  final bool busy;

  /// false: الجسم بياخد المساحة بنفسه (فيوهات فيها Expanded/قائمة داخلية)،
  /// فمش بنحطه جوه سكرول.
  final bool scrollable;

  /// السحب لتحت لتحديث داتا الشاشة. null = الشاشة مش بتقرا داتا متغيرة.
  final Future<void> Function()? onRefresh;

  /// أقصى عرض للمحتوى، وبيتوسّط لما الشاشة أوسع. null = زي ما كان بالظبط:
  /// الشاشات اللي برّه الرحلة مبتتغيرش.
  final double? contentMaxWidth;

  /// مساحة زيادة تحت المحتوى القابل للسكرول، عشان آخر صف يبان كامل وفوقه
  /// هوا لما السكرول يوصل لآخره. صفر = زي ما كان.
  final double footerInset;

  Widget get _list => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.x2,
          AppSpace.screenPadding,
          AppSpace.x6 + footerInset,
        ),
        children: [body],
      );

  @override
  Widget build(BuildContext context) {
    final column = _column;
    final max = contentMaxWidth;
    if (max == null) return column;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: column,
      ),
    );
  }

  Widget get _column => Column(
      children: [
        if (banner != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              0,
              AppSpace.screenPadding,
              AppSpace.blockGap,
            ),
            child: banner,
          ),
        Expanded(
          child: scrollable
              ? (onRefresh == null
                  ? _list
                  : AppRefresh(onRefresh: onRefresh!, child: _list))
              : body,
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
        // الفوتر: ارتفاعه من محتواه، وتحته المساحة الآمنة للجهاز — مفيش
        // ارتفاع ثابت بيزق المحتوى بره الشاشة.
        if (primary != null || secondary != null)
          // الفوتر على سطح صلب: مفيش حاجة بتبان من وراه وهو ثابت.
          ColoredBox(
            color: AppColors.ground,
            child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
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
          ),
          ),
      ],
    );
}
