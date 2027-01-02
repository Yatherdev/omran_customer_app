// شِل رحلة الأوضة: الهيدر والشريطين بيتعملوا مرة واحدة للرحلة كلها،
// والمحتوى بس هو اللي بيتغير مع كل خطوة.
//
// الشِل مابيحسبش خطوات. بيسأل JourneyPlan: «أنا فين في الطلب ده؟»
// ويرسم اللي بيرجعله. عشان كده شريط الخطوات وشريط الأوض وسطر الهيدر
// ما يقدروش يتناقضوا مع أي شاشة تانية في نفس الطلب.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/app_step_bar.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../l10n/app_localizations.dart';

class RoomFlowShell extends ConsumerStatefulWidget {
  const RoomFlowShell({super.key, required this.state, required this.child});

  final GoRouterState state;
  final Widget child;

  @override
  ConsumerState<RoomFlowShell> createState() => _RoomFlowShellState();
}

class _RoomFlowShellState extends ConsumerState<RoomFlowShell> {
  String _requestId = '';

  /// الحفظ بيتم كمان لما التطبيق يروح للخلفية — مش بس لما العميل يدوس.
  AppLifecycleListener? _lifecycle;

  /// آخر قطعة في المسار → مفتاح الخطوة في الخطة. مفيش رقم مكتوب بإيد هنا.
  static const _keyOfLeaf = <String, String>{
    'camera': JourneyPlan.photosPlaceKey,
    'photo-notes': JourneyPlan.photoNotesKey,
    'finish': JourneyPlan.finishKey,
    'usage': JourneyPlan.usageKey,
    'size': JourneyPlan.sizeKey,
    'notes': JourneyPlan.roomNotesKey,
  };

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (s) {
        if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive) {
          _flush();
        }
      },
    );
    _load();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  JourneyController get _journey =>
      ref.read(journeyControllerProvider(_requestId).notifier);

  /// حفظ فوري. مابيمنعش الخروج لو فشل: البيانات بتفضل في الذاكرة
  /// وإعادة المحاولة بتكمل لوحدها.
  Future<void> _flush() async {
    if (_requestId.isEmpty) return;
    await _journey.flush();
  }

  /// الرجوع: الحفظ في الخلفية والرجوع فوري.
  ///
  /// اللي في الشاشة بيتحفظ في الكنترولر قبل الرجوع، والكنترولر بيكمّل
  /// الحفظ وبيعيد المحاولة لو فشل — فمفيش سبب نستنى نداء شبكة قبل ما
  /// العميل يرجع خطوة.
  void _back() {
    unawaited(_flush());
    goBack(context);
  }

  @override
  void didUpdateWidget(covariant RoomFlowShell old) {
    super.didUpdateWidget(old);
    if (_requestId != _requestIdOf(widget.state)) _load();
  }

  String _requestIdOf(GoRouterState state) =>
      state.pathParameters['id'] ?? '';

  Future<void> _load() async {
    _requestId = _requestIdOf(widget.state);
    // قراءة واحدة مشتركة: الشِل بيجهّزها من الكنترولر نفسه اللي الشاشات
    // بتقرا منه، فمفيش قراءة تانية للطلب ولا خطة محسوبة في مكان تاني.
    // فشل القراءة مش بيكسر الشِل: الشاشة اللي جواه بتعرض حالتها، والخطأ
    // بيتسجل بمكانه عشان نعرف الطلب اللي وقع.
    if (_requestId.isEmpty) return;
    try {
      await ref
          .read(journeyControllerProvider(_requestId).notifier)
          .ensureRead();
    } catch (e) {
      AppErrorReporter.instance.report(
        screen: 'room_flow_shell',
        operation: 'load_room_request',
        error: e,
      );
    }
  }

  /// مكان الأوضة في المسار، من الصفر. الرحلة أوضة واحدة، فرقم الخطوة
  /// بيتحسب على أوضة ٠ مهما كان اللي في المسار.
  int get _roomZero => 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plan = journeyPlan;
    final segments = widget.state.uri.pathSegments;
    final leaf = segments.isEmpty ? '' : segments.last;
    final key = _keyOfLeaf[leaf];
    // أي مسار جوه الشِل مش معروف في الخريطة لازم يبان في وضع الـdebug.
    assert(key != null, 'مسار رحلة غير معروف: $leaf');
    final step = plan.stepOf(key ?? JourneyPlan.photosPlaceKey, room: _roomZero);

    final saving = _requestId.isEmpty
        ? JourneySave.idle
        : ref.watch(
            journeyControllerProvider(_requestId).select((s) => s.save),
          );
    // الشريط بيظهر على الشاشة الحالية طول ما الخطوة الجاية بتتجهّز.
    final preparing = _requestId.isEmpty
        ? false
        : ref.watch(
            journeyControllerProvider(_requestId).select((s) => s.preparing),
          );

    return PopScope(
      // زرار رجوع النظام بيحفظ قبل ما يقفل، زي زرار الهيدر.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.ground,
        body: SafeArea(
          child: Column(
            children: [
              AppHeader(
                title: plan.barFor(l10n).nameAt(step),
                subtitle: plan.subtitleAtFor(l10n, step),
                onBack: _back,
              ),
              if (preparing) const AppLoadingBar(),
              AppProgressSteps(
                steps: plan.segments,
                current: plan.segmentOf(step),
              ),
              Expanded(child: widget.child),
              // سطر الحفظ في آخر الشاشة، تحت الزراير: مكانه لوحده فمستحيل
              // يلمس الهيدر أو الشريط في أي شاشة.
              _SaveLine(state: saving, onRetry: _flush),
            ],
          ),
        ),
      ),
    );
  }
}

/// سطر صغير تحت الهيدر: «بيتحفظ…» وهو شغال، وبيختفي لما يخلص.
/// لو فشل بيقول السبب وبيدوس عليه يحاول تاني — من غير ما يوقف العميل.
class _SaveLine extends StatelessWidget {
  const _SaveLine({required this.state, required this.onRetry});

  final JourneySave state;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failed = state == JourneySave.failed;
    // «بيتحفظ» العادي مش بيظهر: الحفظ في الخلفية ومش محتاج سطر.
    // اللي بيظهر هو الفشل بس — لأنه محتاج دوسة من العميل.
    final visible = failed;
    if (!visible) return const SizedBox.shrink();
    // ارتفاعه من محتواه: مفيش ارتفاع ثابت بيقص النص من فوق.
    return GestureDetector(
      onTap: failed ? () => onRetry() : null,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding, AppSpace.s2, AppSpace.screenPadding, AppSpace.s10),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            failed ? l10n.weCouldnTSave2 : l10n.saving,
            style: AppText.of(context).caption
                .copyWith(color: failed ? AppColors.heading : AppColors.faint),
          ),
        ),
      ),
    );
  }
}
