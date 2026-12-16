// شِل رحلة الأوضة: الهيدر والشريطين بيتعملوا مرة واحدة للرحلة كلها،
// والمحتوى بس هو اللي بيتغير مع كل خطوة.
//
// الشِل مابيحسبش خطوات. بيسأل JourneyPlan: «أنا فين في الطلب ده؟»
// ويرسم اللي بيرجعله. عشان كده شريط الخطوات وشريط الأوض وسطر الهيدر
// ما يقدروش يتناقضوا مع أي شاشة تانية في نفس الطلب.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/app_tokens.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/app_step_bar.dart';
import 'full_furnishing_journey.dart';
import 'journey_steps.dart';
import 'order_steps.dart';

class RoomFlowShell extends ConsumerStatefulWidget {
  const RoomFlowShell({super.key, required this.state, required this.child});

  final GoRouterState state;
  final Widget child;

  @override
  ConsumerState<RoomFlowShell> createState() => _RoomFlowShellState();
}

class _RoomFlowShellState extends ConsumerState<RoomFlowShell> {
  List<String> _rooms = const <String>[];
  String _requestId = '';

  /// آخر قطعة في المسار → مفتاح الخطوة في الخطة. مفيش رقم مكتوب بإيد هنا.
  static const _keyOfLeaf = <String, String>{
    'camera': JourneyPlan.designKey,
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
    final request = await ref.read(roomRequestProvider(_requestId).future);
    if (!mounted) return;
    setState(() {
      _rooms = <String>[
        for (final row in (request?['rooms'] as List?) ?? const <dynamic>[])
          if (row is Map) (row['name_ar'] as String?) ?? '',
      ];
    });
  }

  /// مكان الأوضة في المسار، من الصفر.
  int get _roomZero {
    final raw = widget.state.pathParameters['index'] ?? '0';
    return int.tryParse(raw) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final plan = journeyPlanOf(ref, _requestId.isEmpty ? null : _requestId);
    final segments = widget.state.uri.pathSegments;
    final leaf = segments.isEmpty ? '' : segments.last;
    final key = _keyOfLeaf[leaf] ?? JourneyPlan.designKey;
    final step = plan.stepOf(key, room: _roomZero);

    final total = plan.rooms;
    final index = (_roomZero + 1).clamp(1, total);
    final name = index - 1 < _rooms.length ? _rooms[index - 1] : '';
    final rooms = RoomProgress(index: index, total: total, name: name);

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: plan.bar.nameAt(step),
              subtitle: plan.bar.subtitle(step),
              // قبل ما تتختار الأوضة مفيش سطر غرفة — «الغرفة الأولى من واحد ·»
              // من غير اسم كانت بتبان معلّقة.
              roomLabel: name.isEmpty ? null : rooms.line,
              onBack: () => goBack(context),
            ),
            AppRoomsBar(current: rooms.index, total: rooms.total),
            AppProgressSteps(steps: plan.bar, current: step),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}
