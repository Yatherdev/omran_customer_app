// بديل الشاشة الحمرا.
//
// [AppBrokenView] هو اللي بيترسم مكان أي شاشة كسرت في البناء (build) أو
// ظهر فيها خطأ مش متوقع. شكله من هوية عمران، وفيه:
//   - «حصلت مشكلة»
//   - «جرّب تاني»        → بيعيد بناء الواجهة الحالية
//   - «إعادة تشغيل الشاشة» → بيعيد تحميل بيانات الشاشة من الأول
//   - الكود المختصر تحت، عشان الدعم يلاقي الخطأ في السجل.
//
// الملف ده مش بيعتمد على Theme ولا MediaQuery ولا أي حاجة ممكن تكون مش
// موجودة وقت الخطأ، عشان يشتغل حتى لو الشجرة نفسها واقعة.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/app_error_reporter.dart';
import '../core/app_failure.dart';
import '../core/app_recovery.dart';
import 'app_button.dart';
import '../core/theme/theme.dart';

/// آخر خطأ بناء اتسجل، عشان الشاشة الحمرا ما تتسجلش ٦٠ مرة في الثانية.
String _lastBuildTechnical = '';
DateTime _lastBuildAt = DateTime.fromMillisecondsSinceEpoch(0);

class AppBrokenView extends StatelessWidget {
  const AppBrokenView({
    super.key,
    this.failure,
    this.code,
    this.onRetry,
    this.onRestart,
    this.compact = false,
  });

  /// الفشل المترجم. لو null بنستخدم رسالة عامة.
  final AppFailure? failure;

  /// كود يظهر تحت الرسالة (لو مفيش failure).
  final String? code;

  final VoidCallback? onRetry;
  final VoidCallback? onRestart;

  /// نسخة مضغوطة تتحط جوه مكان صغير (مش شاشة كاملة).
  final bool compact;

  /// بيعمل نسخة من تفاصيل خطأ فلاتر: بيسجل الخطأ مرة واحدة ويرجّع الشاشة.
  static Widget fromDetails(FlutterErrorDetails details) {
    final technical = details.exception.toString();
    final now = DateTime.now();
    final repeated = technical == _lastBuildTechnical &&
        now.difference(_lastBuildAt) < const Duration(seconds: 2);
    AppFailure failure;
    if (repeated) {
      failure = AppFailure(
        kind: AppFailureKind.unknown,
        message: 'حصلت مشكلة في الشاشة دي.',
        code: 'UNK',
        operation: 'build',
        technical: technical,
      );
    } else {
      _lastBuildTechnical = technical;
      _lastBuildAt = now;
      failure = AppErrorReporter.instance.reportBuildError(details);
    }
    return AppBrokenView(
      failure: failure,
      onRetry: AppRecovery.rebuildUi,
      onRestart: AppRecovery.restartScreen,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shownCode = code ?? failure?.code ?? '';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: AppColors.ground,
        child: _MaybeSafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final tooSmall = c.hasBoundedHeight && c.maxHeight < 300;
              final tight = compact || tooSmall;
              final content = Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                      Container(
                        width: tight ? 40 : 56,
                        height: tight ? 40 : 56,
                        decoration: const BoxDecoration(
                          color: AppColors.chip,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.error_outline,
                          size: tight ? 20 : 24,
                          color: AppColors.ink2,
                        ),
                      ),
                      SizedBox(height: tight ? AppSpace.x2 : AppSpace.x3),
                      Text(
                        'حصلت مشكلة',
                        textAlign: TextAlign.center,
                        style: AppText.of(context).body.copyWith(color: AppColors.body),
                      ),
                      SizedBox(height: tight ? 2 : AppSpace.x1),
                      Text(
                        'الشاشة دي وقعت مشكلة مش متوقعة. جرّب تاني، ولو فضلت.'
                        'أعد تشغيل الشاشة.',
                        textAlign: TextAlign.center,
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2),
                      ),
                      if (shownCode.isNotEmpty) ...[
                        SizedBox(height: tight ? 2 : AppSpace.x2),
                        Text(
                          'كود: $shownCode',
                          textAlign: TextAlign.center,
                          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink3),
                        ),
                      ],
                      // فيDebug بس: نص الخطأ الحقيقي تحت الكود عشان أي كراش
                      // يتشخّص من على الجهاز. في release مبتظهرش.
                      if (kDebugMode &&
                          (failure?.technical ?? '').isNotEmpty) ...[
                        SizedBox(height: AppSpace.x2),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            failure!.technical,
                            textAlign: TextAlign.center,
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: tight ? AppSpace.x2 : AppSpace.x4),
                      SizedBox(
                        width: 200,
                        child: AppButton(
                          label: 'جرّب تاني',
                          onPressed: onRetry ?? AppRecovery.rebuildUi,
                        ),
                      ),
                      SizedBox(height: tight ? AppSpace.x1 : AppSpace.x2),
                      SizedBox(
                        width: 200,
                        child: AppButtonSecondary(
                          label: 'إعادة تشغيل الشاشة',
                          onPressed: onRestart ?? AppRecovery.restartScreen,
                        ),
                      ),
                    ],
                  ),
                );
              final padded = Padding(
                padding: EdgeInsets.all(tight ? AppSpace.x3 : AppSpace.x6),
                child: content,
              );
              // لو الأب مش محدّد ارتفاع (جوه كولوم مثلاً) السكرول مش مسموح،
              // فبنرجع المحتوى على طول بدل ما نرمي استثناء جوه شاشة الخطأ.
              if (!c.hasBoundedHeight) return padded;
              return SingleChildScrollView(child: padded);
            },
          ),
        ),
      ),
    );
  }
}

/// SafeArea بشرط: وقت الخطأ ممكن MediaQuery ميكونش موجود (خطأ حصل فوق
/// MaterialApp)، وساعتها SafeArea نفسها بترمي وتخلي شاشة الخطأ تفشل.
class _MaybeSafeArea extends StatelessWidget {
  const _MaybeSafeArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context) == null) return child;
    return SafeArea(child: child);
  }
}

/// صفحة «المسار مش موجود» — بتتحل محل صفحة الخطأ الافتراضية بتاعة الراوتر.
class AppRouteNotFoundPage extends StatelessWidget {
  const AppRouteNotFoundPage({super.key, this.location, this.onHome});

  final String? location;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: AppColors.ground,
        child: _MaybeSafeArea(
          child: Center(
            child: SingleChildScrollView(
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
                    child: const Icon(
                      Icons.explore_off_outlined,
                      size: 24,
                      color: AppColors.ink2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.x3),
                  Text(
                    'الصفحة دي مش موجودة',
                    textAlign: TextAlign.center,
                    style: AppText.of(context).body.copyWith(color: AppColors.body),
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Text(
                    'يمكن اللينك قديم أو الصفحة اتشالت. ارجع للرئيسية وكمّل من هناك.',
                    textAlign: TextAlign.center,
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2),
                  ),
                  if (location != null && location!.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      'كود: 404',
                      textAlign: TextAlign.center,
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink3),
                    ),
                  ],
                  const SizedBox(height: AppSpace.x4),
                  SizedBox(
                    width: 200,
                    child: AppButton(
                      label: 'الرئيسية',
                      onPressed: onHome,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
