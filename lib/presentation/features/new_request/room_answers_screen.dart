// أسئلة الأوضة في خطوتين، زي ما التصميم المعتمد رسمهم:
//   • «الطراز والخامات»: الطراز، فئة الخامة، نوع الشغل، الشكل، اللمعة،
//     العلوي والرخامة (مطبخ)، وفتح الأبواب (دريسنج).
//   • «الاستخدام والأجهزة»: إيه اللي محتاجه (ومنها أدراج وضلف)، الأجهزة
//     موجودة ولا لسه، والأجهزة الكهربائية.
//
// الشاشتين نفس الكود: نفس الصفوف، نفس الحفظ، ونفس قراءة الحالة — الفرق
// بس في لستة الأسئلة والخطوة اللي بعدها. عشان كده مفيش شكلين بيتفرّقوا
// مع الوقت.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../data/journey_flow_questions.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'order_steps.dart';
import 'room_journey.dart';
import 'room_localization.dart';
import 'room_question_tiles.dart';
import 'section_content.dart';
import 'section_localization.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';

/// الخطوة اللي الشاشة بتعرضها.
enum RoomAnswersStep { finish, usage }

/// سؤال جاهز للعرض: عنوانه، اختياراته، وهل اختياره متعدد.
class _ShownQuestion {
  const _ShownQuestion({
    required this.key,
    required this.title,
    required this.options,
    required this.multi,
    required this.picked,
    required this.pick,
    this.counter,
  });

  final String key;
  final String title;

  /// (مفتاح الاختيار، النص المعروض)
  final List<(String, String)> options;
  final bool multi;

  /// هل الاختيار ده مختار دلوقتي؟
  final bool Function(String key) picked;

  /// العميل دوس على الاختيار ده.
  final void Function(String key) pick;

  /// سؤال العداد (عدد الكراسي): القيمة الحالية والتغيير.
  final (int, ValueChanged<int>)? counter;
}

class RoomAnswersScreen extends ConsumerStatefulWidget {
  const RoomAnswersScreen({
    super.key,
    required this.requestId,
    required this.index,
    required this.step,
  });

  final String requestId;
  final int index;
  final RoomAnswersStep step;

  @override
  ConsumerState<RoomAnswersScreen> createState() => _RoomAnswersScreenState();
}

class _RoomAnswersScreenState extends ConsumerState<RoomAnswersScreen> {
  bool _loading = true;
  String? _error;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);

  String get _roomName => _room.nameAr;

  String _localizedRoom(AppLocalizations l10n) => localizedRoomName(
        l10n,
        roomKey: _room.roomKey,
        nameAr: _roomName,
        isArabic: l10n.localeName != 'en',
      );

  String _roomInSentence(AppLocalizations l10n) => localizedRoomInSentence(
        l10n,
        roomKey: _room.roomKey,
        nameAr: _roomName,
        isArabic: l10n.localeName != 'en',
      );

  bool get _isKitchen => _roomName.trim() == kKitchenRoomName;

  bool get _hasChairs => _roomName.trim() == kChairsRoom;

  /// الاحتياجات: لستة الأوضة نفسها، ومفتاح الاختيار هو نصه العربي — السيرفر
  /// بيلاقي مفتاحه من الكتالوج وقت الحفظ.
  List<String> get _needsOptions => needsForRoom(_roomName.trim());

  Set<String> _kitchenList(String key) => <String>{
        for (final v in (_room.kitchen?[key] as List?) ?? const <dynamic>[])
          if (v is String) v,
      };

  int get _chairs => int.tryParse(_room.chairs ?? '') ?? 0;

  @override
  void initState() {
    super.initState();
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
      });
      return;
    }
    if (widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).roomNotFoundInRequest;
      });
      return;
    }
    setState(() {
      _loading = false;
      _error = null;
    });
  }

  bool get _usageHasQuestions =>
      _needsOptions.isNotEmpty ||
      _hasChairs ||
      usageQuestionsFor(_roomName).isNotEmpty;

  /// الراوت اللي بعد الخطوة دي، من نفس خطة الرحلة. الخطوة اللي مالهاش
  /// سؤال للأوضة دي بتتخطى.
  String get _nextRoute {
    if (widget.step == RoomAnswersStep.finish) {
      return _routeAfter(_usageHasQuestions ? 'usage' : 'size');
    }
    return _routeAfter('size');
  }

  String _routeAfter(String leaf) =>
      '/request/${widget.requestId}/room/${widget.index}/$leaf';

  // --- الاختيار -----------------------------------------------------------

  /// الأسئلة القديمة بتتكتب في حقولها (زي ما السيرفر متوقع)، والجديدة في
  /// `answers` بمفاتيح الكتالوج. كل اختيار بيروح للكنترولر على طول.
  void _setSingle(FlowQuestion q, String optionKey) {
    final label = q.labelOf(optionKey);
    switch (q.legacyField) {
      case 'style':
        _ctl.setStyle(widget.index, label);
      case 'level':
        _ctl.setLevel(widget.index, label);
      case 'doors':
        _ctl.setDoors(widget.index, label);
      default:
        _ctl.setRoomAnswer(widget.index, q.key, <String>[optionKey]);
    }
  }

  void _toggleMulti(FlowQuestion q, String optionKey) {
    switch (q.legacyField) {
      case 'needs':
        _ctl.toggleNeed(widget.index, optionKey);
      case 'appliances':
        final list = <String>[..._kitchenList('appliances')];
        final label = q.labelOf(optionKey);
        if (list.contains(label)) {
          list.remove(label);
        } else {
          list.add(label);
        }
        _ctl.setKitchen(widget.index, <String, dynamic>{
          'appliances': list,
        });
      default:
        final current = <String>[..._room.answer(q.key)];
        if (current.contains(optionKey)) {
          current.remove(optionKey);
        } else {
          current.add(optionKey);
        }
        _ctl.setRoomAnswer(widget.index, q.key, current);
    }
  }

  bool _isPicked(FlowQuestion q, String optionKey) {
    switch (q.legacyField) {
      case 'style':
        return _room.style == q.labelOf(optionKey);
      case 'level':
        return _room.level == q.labelOf(optionKey);
      case 'doors':
        return _room.doors == q.labelOf(optionKey);
      case 'needs':
        return _room.needs.contains(optionKey);
      case 'appliances':
        return _kitchenList('appliances').contains(q.labelOf(optionKey));
      default:
        return _room.answer(q.key).contains(optionKey);
    }
  }

  // --- لستة الأسئلة ------------------------------------------------------

  List<_ShownQuestion> _questions(AppLocalizations l10n) {
    final isArabic = l10n.localeName != 'en';
    String label(String ar) => isArabic ? ar : englishLabel(ar);

    _ShownQuestion fromFlow(FlowQuestion q, String title) => _ShownQuestion(
          key: q.key,
          title: title,
          options: <(String, String)>[
            for (final o in q.options) (o.key, label(o.labelAr)),
          ],
          multi: q.multi,
          picked: (key) => _isPicked(q, key),
          pick: (key) => q.multi ? _toggleMulti(q, key) : _setSingle(q, key),
        );

    if (widget.step == RoomAnswersStep.finish) {
      return <_ShownQuestion>[
        for (final q in finishQuestionsFor(_roomName))
          fromFlow(
            q,
            switch (q.key) {
              'room.style' => l10n.questionStyle,
              'room.level' => l10n.questionLevel,
              'room.work_type' => l10n.questionWorkType,
              'room.finish_look' => l10n.questionLook,
              'room.gloss' => l10n.questionGloss,
              'room.top_cabinets' => l10n.questionTopCabinets,
              'room.countertop' => l10n.questionCountertop,
              'room.doors' => l10n.questionDoors,
              _ => q.key,
            },
          ),
      ];
    }

    // الاستخدام والأجهزة.
    final shown = <_ShownQuestion>[];
    if (_needsOptions.isNotEmpty) {
      final needsQuestion = FlowQuestion(
        key: 'room.needs',
        legacyField: 'needs',
        multi: true,
        options: <FlowOption>[
          for (final n in _needsOptions) FlowOption(n, n),
        ],
      );
      shown.add(fromFlow(
        needsQuestion,
        _isKitchen ? l10n.questionNeeds : l10n.questionNeedsGeneric,
      ));
    }
    for (final q in usageQuestionsFor(_roomName)) {
      final title = switch (q.key) {
        'room.appliances_exist' => l10n.questionAppliancesExist,
        'room.appliances' => l10n.questionAppliances,
        _ => q.key,
      };
      final item = fromFlow(q, title);
      shown.add(_ShownQuestion(
        key: item.key,
        title: item.title,
        options: item.options,
        multi: item.multi,
        picked: item.picked,
        pick: item.pick,
      ));
    }
    if (_hasChairs) {
      shown.add(_ShownQuestion(
        key: 'room.chairs',
        title: l10n.questionChairs,
        options: const <(String, String)>[],
        multi: false,
        picked: (_) => false,
        pick: (_) {},
        counter: (_chairs, (v) => _ctl.setChairs(widget.index, '$v')),
      ));
    }
    return shown;
  }

  Future<void> _next() async {
    // الاختيار اتسجل في الحالة على طول. الحفظ في الخلفية (debounce)،
    // والانتقال فوري — من غير أي انتظار للشبكة.
    unawaited(_ctl.flush());
    await _ctl.prepareStep(_ctl.ensureRead);
    if (!mounted) return;
    pushOnce(context, _nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.loaded, s.rooms)));
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    final questions = _questions(l10n);
    final answers = questions.fold<int>(
      0,
      (sum, q) => sum + (q.counter != null ? 1 : q.options.length),
    );
    final height = questionRowHeight(questions.length, answers);
    final isFinish = widget.step == RoomAnswersStep.finish;
    final ask = askForRoom(_roomName.trim());

    return AppFlowBody(
      contentMaxWidth: kJourneyContentMaxWidth,
      footerInset: kJourneyFooterInset,
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: l10n.retry,
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      primary: AppButton(
        label: isFinish
            ? nextStepLabelFor(
                l10n,
                journeyPlan.nextLabelOf(JourneyPlan.finishKey, room: widget.index),
              )
            : l10n.continueToRoomSizes(
                _roomName.isEmpty ? l10n.theRoom : _localizedRoom(l10n)),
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
                      _error ?? l10n.roomNotFoundInRequest,
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.danger),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppButtonSecondary(label: l10n.retry, onPressed: _read),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppHero(
                      title: l10n.questionsForRoom(_roomName.isEmpty
                          ? l10n.theRoom
                          : _roomInSentence(l10n)),
                      message: isFinish ? null : l10n.usagePageMessage,
                    ),
                    const SizedBox(height: AppSpace.heroGap),
                    // خطوة مالهاش سؤال للأوضة دي: الصفحة بتفضل مكانها
                    // (العدد ٩ على كل شاشة) وبتقول للعميل يكمّل.
                    if (questions.isEmpty)
                      OmranBanner(
                        message: l10n.noQuestionsForRoom,
                        tone: OmranBannerTone.info,
                        iconPaths: OmranIcons.info,
                      )
                    else
                    // كل سؤال في كارت لوحده: ده اللي المالك طلبه —
                    // عنوان السؤال وكارت اختياراته، وبعده السؤال اللي بعده.
                    for (var i = 0; i < questions.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: AppSpace.x3),
                      QuestionsSheet(
                        // الصفحة نفسها هي اللي بتسكرول: لو الورقة سكرلت
                        // لوحدها، آخر اختيار بيفضل مستخبي تحت الزرار.
                        scrolls: false,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(
                                top: AppSpace.sectionPad),
                            child: QuestionHead(
                              number: i + 1,
                              title: questions[i].title,
                              badge: questions[i].key == 'room.countertop'
                                  ? l10n.countertopNotPriced
                                  : null,
                            ),
                          ),
                          const SizedBox(height: AppSpace.headGap),
                          if (questions[i].counter != null)
                            CounterRow(
                              label: questions[i].title,
                              value: questions[i].counter!.$1,
                              height: height,
                              onChanged: questions[i].counter!.$2,
                            )
                          else
                            for (var j = 0;
                                j < questions[i].options.length;
                                j++) ...<Widget>[
                              if (j > 0)
                                const SizedBox(height: kJourneyRowGap),
                              AnswerRow(
                                label: questions[i].options[j].$2,
                                picked: questions[i]
                                    .picked(questions[i].options[j].$1),
                                height: height,
                                multi: questions[i].multi,
                                onTap: () => questions[i]
                                    .pick(questions[i].options[j].$1),
                              ),
                            ],
                          const SizedBox(height: AppSpace.sectionPad),
                        ],
                      ),
                    ],
                    if (isFinish && ask != null) ...<Widget>[
                      const SizedBox(height: AppSpace.x3),
                      OmranBanner(
                        message: ask,
                        tone: OmranBannerTone.info,
                        iconPaths: OmranIcons.info,
                      ),
                    ],
                  ],
                ),
    );
  }
}
