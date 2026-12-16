// شِل رحلة الأوضة: الهيدر والشريطين بيتعملوا مرة واحدة للرحلة كلها،
// والمحتوى بس هو اللي بيتغير مع كل خطوة. الأرقام بتتقرا من المسار
// ومن الطلب المحفوظ، مش من الشاشة اللي جوه.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/app_tokens.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/app_step_bar.dart';
import 'full_furnishing_journey.dart';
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
  bool _single = false;

  /// رقم الخطوة من آخر قطعة في المسار. في وضع الفرش: camera=1 … notes=5،
  /// وفي وضع الأوضة الواحدة: الصور ١ والمكان ٣ والأسئلة ٥ والمقاسات ٦
  /// والملاحظات ٧ — لأن ملاحظات الصور والأوضة خطوتين قبلها.
  static const _fullStepOf = <String, int>{
    'camera': 1,
    'place': 2,
    'questions': 3,
    'size': 4,
    'notes': 5,
  };
  static const _singleStepOf = <String, int>{
    'camera': 1,
    'place': 3,
    'questions': 5,
    'size': 6,
    'notes': 7,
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
    final request =
        await ref.read(roomRequestProvider(_requestId).future);
    if (!mounted) return;
    setState(() {
      _rooms = <String>[
        for (final row in (request?['rooms'] as List?) ?? const <dynamic>[])
          if (row is Map) (row['name_ar'] as String?) ?? '',
      ];
      // الوضع من journey_mode المحفوظ — NULL يرجع للذاكرة زي النهارده.
      _single = modeOf(
            request,
            ref.read(fullFurnishingProvider).mode,
          ) ==
          OrderJourneyMode.single;
    });
  }

  int get _roomIndex {
    final raw = widget.state.pathParameters['index'] ?? '0';
    final zero = int.tryParse(raw) ?? 0;
    return zero + 1;
  }

  int get _step {
    final segments = widget.state.uri.pathSegments;
    final leaf = segments.isEmpty ? '' : segments.last;
    return (_single ? _singleStepOf : _fullStepOf)[leaf] ?? 1;
  }

  @override
  Widget build(BuildContext context) {
    final total = _rooms.isEmpty ? 1 : _rooms.length;
    final index = _roomIndex.clamp(1, total);
    final name = index - 1 < _rooms.length ? _rooms[index - 1] : '';
    final rooms = RoomProgress(index: index, total: total, name: name);
    final steps = _single ? OrderSteps.singleRoom : OrderSteps.room;

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: steps.nameAt(_step),
              subtitle: steps.subtitle(_step),
              // قبل ما تتختار الأوضة مفيش سطر غرفة — «الغرفة الأولى من واحد ·»
              // من غير اسم كانت بتبان معلّقة.
              roomLabel: name.isEmpty ? null : rooms.line,
              onBack: () => goBack(context),
            ),
            AppRoomsBar(current: rooms.index, total: rooms.total),
            AppProgressSteps(steps: steps, current: _step),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}
