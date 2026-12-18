// شِل رحلة الأوضة: الهيدر والشريطين بيتعملوا مرة واحدة للرحلة كلها،
// والمحتوى بس هو اللي بيتغير مع كل خطوة.
//
// الشِل مابيحسبش خطوات. بيسأل JourneyPlan: «أنا فين في الطلب ده؟»
// ويرسم اللي بيرجعله. عشان كده شريط الخطوات وشريط الأوض وسطر الهيدر
// ما يقدروش يتناقضوا مع أي شاشة تانية في نفس الطلب.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/app_step_bar.dart';
import 'full_furnishing_journey.dart';
import 'journey_steps.dart';
import '../../navigation/app_nav.dart';
import '../../../core/theme/theme.dart';

class RoomFlowShell extends ConsumerStatefulWidget {
  const RoomFlowShell({super.key, required this.state, required this.child});

  final GoRouterState state;
  final Widget child;

  @override
  ConsumerState<RoomFlowShell> createState() => _RoomFlowShellState();
}

class _RoomFlowShellState extends ConsumerState<RoomFlowShell> {
  String _requestId = '';

  /// آخر قطعة في المسار → مفتاح الخطوة في الخطة. مفيش رقم مكتوب بإيد هنا.
  static const _keyOfLeaf = <String, String>{
    'camera': JourneyPlan.designKey,
    'photo-notes': JourneyPlan.photoNotesKey,
    'place': JourneyPlan.placeKey,
    'questions': JourneyPlan.questionsKey,
    'size': JourneyPlan.sizeKey,
    'notes': JourneyPlan.roomNotesKey,
  };

  @override
  void initState() {
    super.initState();
    _load();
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
    // قراءة واحدة مشتركة: الشِل بيجهّزها، والشاشات بتستنى نفس النتيجة.
    // فشل القراءة مش بيكسر الشِل: الشاشة اللي جواه بتعرض حالتها، والخطأ
    // بيتسجل بمكانه عشان نعرف الطلب اللي وقع.
    try {
      await ref.read(roomRequestProvider(_requestId).future);
    } catch (e) {
      AppErrorReporter.instance.report(
        screen: 'room_flow_shell',
        operation: 'load_room_request',
        error: e,
      );
    }
  }

  /// مكان الأوضة في المسار، من الصفر.
  int get _roomZero {
    final raw = widget.state.pathParameters['index'] ?? '0';
    // رقم مش رقم في المسار كان بيكسر الشاشة (int.parse).
    return safeIndexParam(raw);
  }

  @override
  Widget build(BuildContext context) {
    final plan = journeyPlanOf(ref, _requestId.isEmpty ? null : _requestId);
    final segments = widget.state.uri.pathSegments;
    final leaf = segments.isEmpty ? '' : segments.last;
    final key = _keyOfLeaf[leaf];
    // أي مسار جوه الشِل مش معروف في الخريطة لازم يبان في وضع الـdebug.
    assert(key != null, 'مسار رحلة غير معروف: $leaf');
    final step = plan.stepOf(key ?? JourneyPlan.designKey, room: _roomZero);

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: plan.bar.nameAt(step),
              subtitle: plan.bar.subtitle(step),
              onBack: () => goBack(context),
            ),
            AppProgressSteps(
              steps: plan.segments,
              current: plan.segmentOf(step),
            ),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}
