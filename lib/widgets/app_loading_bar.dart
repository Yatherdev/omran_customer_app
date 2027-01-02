// شريط تحميل رفيع تحت الـapp bar — زي أمازون.
//
// بدل السبنر في نص الشاشة أو السكيلتون: الشريط بيمشي في أول الشاشة، والمحتوى
// اللي كان معروض بيفضل مكانه لحد ما الجديد يوصل.
//
// الشريط بيقبل قيمة حقيقية (0..1) لما الشاشة تعرف هي وصلت فين، ومعاها سطر
// نص، ومهلة: لو التحميل عدّى المهلة ولسه مخلصش، بيقولها للعميل ويديله طريق
// يعيد المحاولة بدل ما يفضل يلف على نفسه من غير تفسير.

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

class AppLoadingBar extends StatefulWidget {
  const AppLoadingBar({
    super.key,
    this.value,
    this.label,
    this.timeout = const Duration(seconds: 10),
    this.onRetry,
    this.retryLabel,
    this.slowLabel,
  });

  /// تقدّم حقيقي من ٠ لـ١. لو null الشريط بيفضل لا نهائي (سلوك الشاشات القديمة).
  final double? value;

  /// سطر صغير تحت الشريط.
  final String? label;

  /// بعد المدة دي من غير نتيجة بيظهر تنبيه «بياخد وقت».
  final Duration timeout;

  /// لو موجود، بيظهر زرار إعادة محاولة مع التنبيه.
  final VoidCallback? onRetry;

  /// لو null، السطر بياخد نصه من ملف الترجمة بلغة الشاشة.
  final String? retryLabel;
  final String? slowLabel;

  @override
  State<AppLoadingBar> createState() => _AppLoadingBarState();
}

class _AppLoadingBarState extends State<AppLoadingBar> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant AppLoadingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeout != widget.timeout) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (widget.timeout <= Duration.zero) return;
    _timer = Timer(widget.timeout, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // من غير Expanded: الشريط بيتحط كـbody جوه AppFlowBody، والـbody بيقعد
    // جوه ListView بارتفاع مفتوح — وExpanded جوه ارتفاع مفتوح بيفشل
    // (RenderFlex children have non-zero flex but incoming height constraints
    // are unbounded). في المساحة المفتوحة الشريط بياخد ارتفاعه بس، ولو الأب
    // إدّاه ارتفاع مقفول الـColumn بيتمدد لوحده من غير Expanded.
    // الشاشات اللي مابتبعتش نص (كل الشاشات القديمة) بتفضل زي ما هي بالحرف:
    // شريط بس، من غير أي كلام ولا تنبيه — حتى بعد المهلة.
    final l10n = AppLocalizations.of(context);
    final optedIn = widget.label != null || widget.onRetry != null;
    final text = !optedIn
        ? ''
        : _slow
            ? (widget.slowLabel ?? l10n.loadingSlow)
            : (widget.label ?? '');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 2.5,
          child: LinearProgressIndicator(
            value: widget.value?.clamp(0.0, 1.0),
            minHeight: 2.5,
            backgroundColor: AppColors.page,
            color: AppColors.primary,
          ),
        ),
        if (text.isNotEmpty || (optedIn && _slow && widget.onRetry != null))
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.x2,
              0,
              0,
            ),
            child: Row(
              children: [
                if (text.isNotEmpty)
                  Expanded(
                    child: Text(
                      text,
                      style: AppText.of(context).caption.copyWith(
                        color: _slow ? AppColors.textSecondary : AppColors.muted,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (optedIn && _slow && widget.onRetry != null)
                  TextButton(
                    onPressed: widget.onRetry,
                    child: Text(widget.retryLabel ?? l10n.retry),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
