// SCREEN 3: أسئلة الأوضة (الطراز والمستوى والاحتياجات والأبواب)
// المقاسات راحت لشاشة لوحدها (room_size_screen). الاختيارات بتتكتب
// في مكان الأوضة دي في الطلب.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'section_content.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';

/// ارتفاع الورقة المتاح للصفوف: ٥٦٣ ناقص ٧ هامش أمان.
const _sheetRoom = 556.0;

/// نوع الإجابة: بيفرّق بين الاختيارات المختلفة اللي بتتخزن في حقول مختلفة.
enum _AnswerKind { style, level, needs, doors, storage, appliances, chairs }

/// سؤال واحد زي ما الشاشة بتقراه: عنوانه، اختياراته، وهل اختياره متعدد.
class _QuestionData {
  const _QuestionData(this.id, this.title, this.options,
      {required this.multi, required this.kind});

  /// مفتاح السؤال: style · level · needs · doors
  final String id;
  final String title;
  final List<String> options;
  final bool multi;
  final _AnswerKind kind;
}

class RoomQuestionsScreen extends ConsumerStatefulWidget {
  const RoomQuestionsScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;
  final int index;

  @override
  ConsumerState<RoomQuestionsScreen> createState() =>
      _RoomQuestionsScreenState();
}

class _RoomQuestionsScreenState extends ConsumerState<RoomQuestionsScreen> {
  final Set<String> _needs = <String>{};
  final Set<String> _storage = <String>{};
  final Set<String> _appliances = <String>{};
  int _chairs = 0;

  RoomLoad? _load;
  String _style = 'مش متأكد';
  String _level = 'رشّح لي';
  String _doors = 'مش متأكد · انصحوني';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  /// الأسئلة اللي العميل لمسها — «جرّب تاني» بيقرا تاني بس
  /// مابيستبدلش اختياراته بالمحفوظ.
  final Set<_AnswerKind> _touched = <_AnswerKind>{};

  String get _roomName => _load?.name ?? '';

  List<String> get _needsOptions => needsForRoom(_roomName.trim());

  String? get _ask => askForRoom(_roomName.trim());

  bool get _withDoors => roomHasDoors(_roomName.trim());

  bool get _isKitchen => _roomName.trim() == kKitchenRoom;

  bool get _hasChairs => _roomName.trim() == kChairsRoom;

  /// الأسئلة بتتبني من حالة الأوضة: الطراز ومستوى الخامات في كل الأوض.
  /// وبعدهم «إيه المهم بالنسبالك» لو الأوضة ليها لستة، والأبواب للدريسنج بس.
  List<_QuestionData> get _questions => <_QuestionData>[
        const _QuestionData('style', 'الطراز', kStyles,
            multi: false, kind: _AnswerKind.style),
        const _QuestionData('level', 'مستوى الخامات', kLevels,
            multi: false, kind: _AnswerKind.level),
        if (_needsOptions.isNotEmpty)
          _QuestionData('needs', 'إيه المهم بالنسبالك', _needsOptions,
              multi: true, kind: _AnswerKind.needs),
        if (_withDoors)
          const _QuestionData('doors', 'الأبواب بتفتح إزاي؟', kDoorOptions,
              multi: false, kind: _AnswerKind.doors),
        if (_isKitchen) ...< _QuestionData>[
          const _QuestionData('storage', 'التخزين في المطبخ',
              kKitchenStorageOptions, multi: true, kind: _AnswerKind.storage),
          const _QuestionData('appliances', 'الأجهزة الكهربائية',
              kKitchenApplianceOptions, multi: true, kind: _AnswerKind.appliances),
        ],
        if (_hasChairs)
          const _QuestionData('chairs', 'عدد الكراسي', <String>[],
              multi: false, kind: _AnswerKind.chairs),
      ];

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final load = roomLoadFromRequest(
      await ref.read(roomRequestProvider(widget.requestId).future),
      widget.requestId,
      widget.index,
    );
    if (!mounted) return;
    if (!load.ok) {
      setState(() {
        _load = load;
        _loading = false;
        _error = load.error;
      });
      return;
    }
    // لو الأوضة مالهاش أسئلة اختيارية، مفيش صفحة فاضية: بنكمّل على المقاسات.
    if (!roomHasQuestions(load.name)) {
      if (!mounted) return;
      context.pushReplacement(
        '/request/${widget.requestId}/room/${widget.index}/size',
      );
      return;
    }
    // بنرجّع المحفوظ للأسئلة اللي العميل لسه ما لمسهاش —
    // «جرّب تاني» ميضيّعش اختياراته.
    if (!_touched.contains(_AnswerKind.needs)) {
      final savedNeeds = (load.room['needs'] as List?) ?? const <dynamic>[];
      _needs
        ..clear()
        ..addAll(savedNeeds.whereType<String>());
    }
    final style = load.room['style'];
    if (!_touched.contains(_AnswerKind.style) &&
        style is String &&
        style.isNotEmpty) {
      _style = style;
    }
    final level = load.room['level'];
    if (!_touched.contains(_AnswerKind.level) &&
        level is String &&
        level.isNotEmpty) {
      _level = level;
    }
    final doors = load.room['doors'];
    if (!_touched.contains(_AnswerKind.doors) &&
        doors is String &&
        doors.isNotEmpty) {
      _doors = doors;
    }
    final kitchen = load.room['kitchen'];
    if (kitchen is Map) {
      if (!_touched.contains(_AnswerKind.storage)) {
        _storage
          ..clear()
          ..addAll(
              (kitchen['storage'] as List?)?.whereType<String>() ?? const []);
      }
      if (!_touched.contains(_AnswerKind.appliances)) {
        _appliances
          ..clear()
          ..addAll((kitchen['appliances'] as List?)
                  ?.whereType<String>() ??
              const []);
      }
    }
    final chairs = load.room['chairs'];
    if (!_touched.contains(_AnswerKind.chairs) && chairs is num) {
      _chairs = chairs.toInt();
    }
    setState(() {
      _load = load;
      _loading = false;
      _error = null;
    });
  }

  bool _isPicked(_QuestionData question, int option) {
    final value = question.options[option];
    switch (question.kind) {
      case _AnswerKind.style:
        return _style == value;
      case _AnswerKind.level:
        return _level == value;
      case _AnswerKind.needs:
        return _needs.contains(value);
      case _AnswerKind.doors:
        return _doors == value;
      case _AnswerKind.storage:
        return _storage.contains(value);
      case _AnswerKind.appliances:
        return _appliances.contains(value);
      case _AnswerKind.chairs:
        return false;
    }
  }

  void _pick(_QuestionData question, int option) {
    final value = question.options[option];
    setState(() {
      _touched.add(question.kind);
      switch (question.kind) {
        case _AnswerKind.style:
          _style = value;
        case _AnswerKind.level:
          _level = value;
        case _AnswerKind.doors:
          _doors = value;
        case _AnswerKind.needs:
          if (_needs.contains(value)) {
            _needs.remove(value);
          } else {
            _needs.add(value);
          }
        case _AnswerKind.storage:
          if (_storage.contains(value)) {
            _storage.remove(value);
          } else {
            _storage.add(value);
          }
        case _AnswerKind.appliances:
          if (_appliances.contains(value)) {
            _appliances.remove(value);
          } else {
            _appliances.add(value);
          }
        case _AnswerKind.chairs:
          break;
      }
    });
  }

  Future<void> _next() async {
    final load = _load;
    if (load == null || !load.ok) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final room = Map<String, dynamic>.from(load.room);
      room['needs'] = _needs.toList();
      room['style'] = _style;
      room['level'] = _level;
      if (_withDoors) room['doors'] = _doors;
      if (_isKitchen) {
        room['kitchen'] = <String, dynamic>{
          'storage': _storage.toList(),
          'appliances': _appliances.toList(),
        };
      }
      if (_hasChairs) room['chairs'] = _chairs;
      await saveRoom(
        ref.read(requestRepositoryProvider),
        widget.requestId,
        widget.index,
        room,
      );
      ref.invalidate(roomRequestProvider(widget.requestId));
      if (!mounted) return;
      // الدفع بيستنى الطلب يبقى مقروء — متجهز من الشِل أصلاً.
      setState(() => _saving = true);
      await ref.read(roomRequestProvider(widget.requestId).future);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/room/${widget.index}/size');
    } catch (e) {
      logError('room_questions_screen._next', e);
      if (mounted) setState(() => _error = 'الأسئلة ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = _load;
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، المحتوى مكانه سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = load != null && load.ok;

    // نفس الأسئلة اللي الشاشة بتقراها، بالترتيب ده.
    final questions = _questions;
    // العداد (عدد الكراسي) بيحجز صف واحد مكانه في حساب الارتفاع.
    final answers = questions.fold<int>(
        0,
        (sum, q) =>
            sum + (q.kind == _AnswerKind.chairs ? 1 : q.options.length));
    final height = _rowHeight(questions.length, answers);
    final scrolls = height <= AppSize.rowMin &&
        (AppSize.rowMin * answers +
                AppSpace.rowGap * (answers - questions.length) +
                48 * questions.length) >
            _sheetRoom;

    return AppFlowBody(
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      primary: AppButton(
        label:
            'كمّل لمقاسات ${_roomName.isEmpty ? 'الأوضة' : _roomName}',
        onPressed: _loading || _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : !ready
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      load?.error ?? 'مش قادرين نقرأ الأوضة',
                      style: AppType.of(context).caption
                          .copyWith(color: AppColors.danger),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppButtonSecondary(
                      label: 'جرّب تاني',
                      onPressed: _read,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'أسئلة ${_roomName.isEmpty ? 'الأوضة' : _roomName}',
                      style: AppType.of(context).hero17.copyWith(color: AppColors.ink),
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Text(
                      'اختيارات سريعة. كل إجابة بتساعد الخبير يفهم الأوضة من غير مكالمة.',
                      style:
                          AppType.of(context).caption.copyWith(color: AppColors.ink2),
                    ),
                    const SizedBox(height: AppSpace.heroGap),
                    _Sheet(
                      scrolls: scrolls,
                      children: <Widget>[
                        for (var i = 0; i < questions.length; i++) ...<Widget>[
                          if (i > 0)
                            const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.divider),
                          Padding(
                            padding: const EdgeInsets.only(
                                top: AppSpace.sectionPad),
                            child: _QuestionHead(
                                number: i + 1, title: questions[i].title),
                          ),
                          const SizedBox(height: AppSpace.headGap),
                          if (questions[i].kind == _AnswerKind.chairs)
                            _CounterRow(
                              label: questions[i].title,
                              value: _chairs,
                              height: height,
                              onChanged: (v) => setState(() {
                                    _chairs = v;
                                    _touched.add(_AnswerKind.chairs);
                                  }),
                            )
                          else
                            for (var j = 0;
                                j < questions[i].options.length;
                                j++) ...<Widget>[
                              if (j > 0)
                                const SizedBox(height: AppSpace.rowGap),
                              _AnswerRow(
                                label: questions[i].options[j],
                                picked: _isPicked(questions[i], j),
                                height: height,
                                multi: questions[i].multi,
                                onTap: () => _pick(questions[i], j),
                              ),
                            ],
                          const SizedBox(height: AppSpace.sectionPad),
                        ],
                      ],
                    ),
                    if (_ask != null) ...<Widget>[
                      const SizedBox(height: AppSpace.x3),
                      AppBanner(
                        message: _ask!,
                        tone: AppBannerTone.info,
                        iconPaths: OmranIcons.info,
                      ),
                    ],
                  ],
                ),
    );
  }
}

/// رأس قسم: دايرة رقم السؤال، والعنوان.
class _QuestionHead extends StatelessWidget {
  const _QuestionHead({required this.number, required this.title});

  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.numCircle,
      child: Row(
        children: [
          Container(
            width: AppSize.numCircle,
            height: AppSize.numCircle,
            decoration: BoxDecoration(
              color: AppColors.chip,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            child: Center(
              child: Text(
                arDigits(number),
                style: AppType.of(context).numCircleText
                    .copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          Expanded(
            child: Text(
              title,
              style:
                  AppType.of(context).sectionHead.copyWith(color: AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// صف اختيار واحد. [multi] بيغيّر شكل العلامة من دايرة لمربع،
/// وبيتحدد من نوع السؤال اللي الشاشة شايلاه أصلاً.
class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.label,
    required this.picked,
    required this.height,
    required this.multi,
    required this.onTap,
  });

  final String label;
  final bool picked;
  final double height;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        height: height,
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
        decoration: BoxDecoration(
          color: picked ? AppColors.rowFillPicked : AppColors.rowFill,
          borderRadius: BorderRadius.circular(AppRadius.row),
          border: Border.all(
            color: picked ? AppColors.primary : AppColors.rowBorder,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style:
                    (picked ? AppType.of(context).rowLabelPicked : AppType.of(context).rowLabel)
                        .copyWith(color: AppColors.ink),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.x2),
            _Mark(picked: picked, multi: multi),
          ],
        ),
      ),
    );
  }
}

/// صف العداد: نفس شكل صف الاختيار، بس بعلامة + و− بدل الدايرة.
/// بيبدأ من صفر والعميل يزيد ويقلل على طول.
class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.height,
    required this.onChanged,
  });

  final String label;
  final int value;
  final double height;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      decoration: BoxDecoration(
        color: AppColors.rowFill,
        borderRadius: BorderRadius.circular(AppRadius.row),
        border: Border.all(color: AppColors.rowBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppType.of(context).rowLabel.copyWith(color: AppColors.ink),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          _CounterButton(
            paths: OmranIcons.minus,
            onTap: value > 0 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 34,
            child: Center(
              child: Text(
                arDigits(value),
                style: AppType.of(context).rowLabelPicked.copyWith(color: AppColors.ink),
              ),
            ),
          ),
          _CounterButton(
            paths: OmranIcons.plus,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

/// زرار + أو − صغير جوه صف العداد. نفس حدود الديزاين: ورقي بإطار رفيع.
class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.paths, this.onTap});

  final String paths;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.paper,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.radioBorder),
        ),
        child: Center(
          child: AppIcon(paths, size: 12, color: AppColors.ink2),
        ),
      ),
    );
  }
}

/// العلامة: دايرة للسؤال اللي اختياره واحد، ومربع للسؤال اللي اختياره متعدد.
class _Mark extends StatelessWidget {
  const _Mark({required this.picked, required this.multi});

  final bool picked;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final radius = multi ? BorderRadius.circular(4) : null;
    return Container(
      width: AppSize.radio,
      height: AppSize.radio,
      decoration: BoxDecoration(
        color: picked ? AppColors.primary : AppColors.paper,
        shape: multi ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: radius,
        border: Border.all(
          color: picked ? AppColors.primary : AppColors.radioBorder,
          width: 1.6,
        ),
      ),
      child: picked
          ? Center(
              child: multi
                  ? const AppIcon(OmranIcons.check,
                      size: 10, color: AppColors.onAccent)
                  : Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AppColors.rowFillPicked,
                        shape: BoxShape.circle,
                      ),
                    ),
            )
          : null,
    );
  }
}

/// الورقة: كل الأسئلة في ورقة واحدة، مفصولة بخطوط رقيقة،
/// وبتسكرول لوحدها لو المحتوى أطول من الشاشة.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.children, required this.scrolls});

  final List<Widget> children;
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final body =
        Column(mainAxisSize: MainAxisSize.min, children: children);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.inputBorder, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Stack(
          children: [
            if (scrolls)
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sheetPadH),
                child: body,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sheetPadH),
                child: body,
              ),
            // تلاشي آخر الورقة، عشان يبان إن فيه باقي. بيظهر بس لما بيسكرول.
            if (scrolls)
              Positioned(
                left: 1,
                right: 1,
                bottom: 1,
                height: AppSize.sheetFade,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        bottom:
                            Radius.circular(AppRadius.card - 1),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.3, 1], // شفاف لحد ٣٠٪ من فوق، وبعدها أبيض كامل
                        colors: [
                          Colors.transparent,
                          AppColors.paper,
                          AppColors.paper,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ارتفاع صف واحد من عدد الأسئلة وإجمالي الاختيارات.
/// ٤٨ = رأس القسم، ٤ = المسافة بين الصفوف، ٥٥٦ = مساحة الورقة.
double _rowHeight(int questions, int answers) {
  if (answers == 0) return AppSize.rowMax;
  final room = (_sheetRoom -
          48 * questions -
          AppSpace.rowGap * (answers - questions)) /
      answers;
  return room.clamp(AppSize.rowMin, AppSize.rowMax);
}
