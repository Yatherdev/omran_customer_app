// أسئلة الأوضة (الطراز والمستوى والاحتياجات والأبواب)
// المقاسات راحت لشاشة لوحدها (room_size_screen). الاختيارات بتتكتب
// في مكان الأوضة دي في الطلب.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_skeleton.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'section_content.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';
import 'room_localization.dart';
import 'section_localization.dart';

part 'room_questions_rows.dart';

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

  /// عنوان السؤال باللغة اللي العميل شايفها. [title] بيفضل عربي لأنه هو
  /// المفتاح اللي الشاشة والاختبارات بتقارن بيه.
  String titleFor(AppLocalizations l10n) => switch (id) {
        'style' => l10n.questionStyle,
        'level' => l10n.questionLevel,
        'needs' => l10n.questionNeeds,
        'doors' => l10n.questionDoors,
        'storage' => l10n.questionStorage,
        'appliances' => l10n.questionAppliances,
        'chairs' => l10n.questionChairs,
        _ => title,
      };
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
  // مفيش بيانات طلب في الشاشة: كل الإجابات بتتقرا من الكنترولر وبتتكتب فيه.
  bool _loading = true;
  String? _error;

  /// رسالة الخطأ الافتراضية لما مفيش نص من الكنترولر — بتتحوّل للغة وقت
  /// الرسم، مش وقت القراءة (مفيش context في initState).
  _ReadFallback? _readFallback;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);

  Set<String> get _needs => _room.needs.toSet();

  Set<String> _kitchenList(String key) => <String>{
        for (final v in (_room.kitchen?[key] as List?) ?? const <dynamic>[])
          if (v is String) v,
      };

  Set<String> get _storage => _kitchenList('storage');

  Set<String> get _appliances => _kitchenList('appliances');

  int get _chairs => int.tryParse(_room.chairs ?? '') ?? 0;

  String get _style => _room.style ?? 'مش متأكد';

  String get _level => _room.level ?? 'رشّح لي';

  String get _doors => _room.doors ?? 'مش متأكد · انصحوني';

  String get _roomName => _room.nameAr;

  /// اسم الأوضة بلغة العميل: القيمة العربي هي المفتاح، والاسم المترجم للعرض.
  String _localizedRoom(AppLocalizations l10n) => localizedRoomName(
        l10n,
        roomKey: _room.roomKey,
        nameAr: _roomName,
        isArabic: l10n.localeName != 'en',
      );

  /// نفس الاسم جوه جملة: «Questions about the kitchen».
  String _roomInSentence(AppLocalizations l10n) => localizedRoomInSentence(
        l10n,
        roomKey: _room.roomKey,
        nameAr: _roomName,
        isArabic: l10n.localeName != 'en',
      );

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
    // بيانات الرحلة في الكنترولر خلاص: الشاشة بتفتح مليانة على طول،
    // ومفيش فريم فاضي قبل ما القراءة ترجع.
    _loading = !ref.read(journeyControllerProvider(widget.requestId)).loaded;
    _read();
  }

  Future<void> _read() async {
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded || state.readFailed) {
      setState(() {
        _loading = false;
        _error = state.errorFor(
          isArabic: AppLocalizations.of(context).localeName != 'en',
        );
        _readFallback = state.error == null ? _ReadFallback.read : null;
      });
      return;
    }
    if (widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _readFallback = _ReadFallback.roomMissing;
      });
      return;
    }
    // لو الأوضة مالهاش أسئلة اختيارية، مفيش صفحة فاضية: بنكمّل على المقاسات.
    if (!roomHasQuestions(_roomName)) {
      replaceOnce(context, 
        '/request/${widget.requestId}/room/${widget.index}/size',
      );
      return;
    }
    setState(() {
      _loading = false;
      _error = null;
      _readFallback = null;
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
    // كل اختيار بيتكتب في الكنترولر على طول — مفيش حالة محلية تتزامن.
    switch (question.kind) {
      case _AnswerKind.style:
        _ctl.setStyle(widget.index, value);
      case _AnswerKind.level:
        _ctl.setLevel(widget.index, value);
      case _AnswerKind.doors:
        _ctl.setDoors(widget.index, value);
      case _AnswerKind.needs:
        _ctl.toggleNeed(widget.index, value);
      case _AnswerKind.storage:
        _setKitchenList('storage', value);
      case _AnswerKind.appliances:
        _setKitchenList('appliances', value);
      case _AnswerKind.chairs:
        break;
    }
  }

  /// قائمة المطبخ بتتبعت كاملة مع القائمة التانية — الاتنين في نفس الحقل.
  void _setKitchenList(String key, String value) {
    final list = <String>[..._kitchenList(key)];
    if (list.contains(value)) {
      list.remove(value);
    } else {
      list.add(value);
    }
    _ctl.setKitchen(widget.index, <String, dynamic>{
      'storage': key == 'storage' ? list : _storage.toList(),
      'appliances': key == 'appliances' ? list : _appliances.toList(),
    });
  }

  Future<void> _next() async {
    // الاختيار اتسجل في الحالة على طول. الحفظ في الخلفية (debounce)،
    // والانتقال فوري — من غير أي انتظار للشبكة.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز والشريط شغال، وبعدها بننتقل.
    await _ctl.prepareStep(_ctl.ensureRead);
    if (!mounted) return;
    pushOnce(context, '/request/${widget.requestId}/room/${widget.index}/size');
  }

  /// نص الخطأ الافتراضي باللغة الحالية.
  String _fallbackMessage(AppLocalizations l10n) => switch (_readFallback) {
        _ReadFallback.roomMissing => l10n.roomNotFoundInRequest,
        _ => l10n.weCouldnTRead,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.loaded, s.rooms)));
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، المحتوى مكانه سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;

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
      banner: _error == null && _readFallback == null
          ? null
          : OmranBanner(
              message: _error ?? _fallbackMessage(l10n),
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: l10n.retry,
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      primary: AppButton(
        label:
            l10n.continueToRoomSizes(_roomName.isEmpty ? l10n.theRoom : _localizedRoom(l10n)),
        onPressed: _loading ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: l10n.back,
        onPressed: () => goBack(context),
      ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : !ready
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _error ?? _fallbackMessage(l10n),
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.danger),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppButtonSecondary(
                      label: l10n.retry,
                      onPressed: _read,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.questionsForRoom(_roomName.isEmpty ? l10n.theRoom : _roomInSentence(l10n)),
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.ink),
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Text(
                      l10n.quickChoicesEveryAnswer,
                      style:
                          AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2),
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
                                number: i + 1, title: questions[i].titleFor(l10n)),
                          ),
                          const SizedBox(height: AppSpace.headGap),
                          if (questions[i].kind == _AnswerKind.chairs)
                            _CounterRow(
                              label: questions[i].titleFor(l10n),
                              value: _chairs,
                              height: height,
                              onChanged: (v) =>
                                  _ctl.setChairs(widget.index, '$v'),
                            )
                          else
                            for (var j = 0;
                                j < questions[i].options.length;
                                j++) ...<Widget>[
                              if (j > 0)
                                const SizedBox(height: AppSpace.rowGap),
                              _AnswerRow(
                                label: l10n.localeName == 'en'
                                    ? englishLabel(questions[i].options[j])
                                    : questions[i].options[j],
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
                      OmranBanner(
                        message: _ask!,
                        tone: OmranBannerTone.info,
                        iconPaths: OmranIcons.info,
                      ),
                    ],
                  ],
                ),
    );
  }
}

/// أي رسالة افتراضية تنفع تتعرض لما القراءة تفشل من غير نص من الكنترولر.
enum _ReadFallback { read, roomMissing }
