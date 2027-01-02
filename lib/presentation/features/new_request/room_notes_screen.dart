// ملاحظات الأوضة
// آخر خطوة في كل أوضة. الصور مرقّمة فوق، والملاحظة بتتكتب في الأوضة نفسها.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'room_question_tiles.dart';
import 'room_localization.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';

/// «محتاج الشغل إمتى؟» — الاختيارات بمفاتيح الكتالوج (order.finish_time).
const List<(String, String)> _finishTimesAr = <(String, String)>[
  ('within_month', 'خلال شهر'),
  ('one_to_three', 'من شهر لـ٣ شهور'),
  ('more_than_three', 'أكتر من ٣ شهور'),
  ('undecided', 'مش محدد'),
];

class RoomNotesScreen extends ConsumerStatefulWidget {
  const RoomNotesScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;
  final int index;

  @override
  ConsumerState<RoomNotesScreen> createState() => _RoomNotesScreenState();
}

class _RoomNotesScreenState extends ConsumerState<RoomNotesScreen> {
  // مفيش بيانات طلب في الشاشة: الملاحظة والصور من الكنترولر.
  final TextEditingController _notes = TextEditingController();
  bool _loading = true;
  String? _error;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);
  String get _roomName => _room.nameAr;

  String? get _finishTime => _journey.project.finishTime;

  String _finishTimeLabel(AppLocalizations l10n, String key) => switch (key) {
        'within_month' => l10n.finishTimeWithinMonth,
        'one_to_three' => l10n.finishTimeOneToThree,
        'more_than_three' => l10n.finishTimeMoreThanThree,
        'undecided' => l10n.finishTimeUndecided,
        _ => key,
      };

  @override
  void initState() {
    super.initState();
    _notes.addListener(_onTyped);
    _read();
  }

  @override
  void dispose() {
    _notes.removeListener(_onTyped);
    _notes.dispose();
    super.dispose();
  }

  /// كل حرف بيتكتب في الكنترولر — الحفظ عليه هو (مش على زرار).
  void _onTyped() => _ctl.setRoomNotes(widget.index, _notes.text);

  Future<void> _read() async {
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded || state.readFailed) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).requestReadError;
      });
      return;
    }
    // «جرّب تاني» ميكتبش فوق ملاحظات المستخدم — بنملا المحفوظ
    // بس لو الخانة فاضية.
    if (_notes.text.isEmpty) _notes.text = _room.notes;
    setState(() {
      _loading = false;
      _error = null;
    });
  }

  Future<void> _next() async {
    _ctl.setRoomNotes(widget.index, _notes.text);
    // الحفظ في الخلفية والانتقال فوري: البيانات في الكنترولر،
    // ولو الحفظ فشل بيرجع يحاول لوحده.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز والشريط شغال، وبعدها بننتقل.
    await _ctl.prepareStep(_ctl.ensureRead);
    if (!mounted) return;
    // بعد الملاحظات وميعاد الشغل: المراجعة. الرحلة أوضة واحدة، فمفيش
    // أوضة تانية بعدها.
    pushOnce(context, '/request/${widget.requestId}/review');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    // جوه الجملة: «Your notes on the kitchen».
    final roomInSentence = localizedRoomInSentence(
      l10n,
      roomKey: _room.roomKey,
      nameAr: _roomName,
      isArabic: isArabic,
    );
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(
      journeyControllerProvider(widget.requestId).select(
        (s) => (s.loaded, s.rooms, s.photos, s.save == JourneySave.saving),
      ),
    );
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان المحتوى سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    final plan = journeyPlan;
    return AppFlowScaffold(
      contentMaxWidth: kJourneyContentMaxWidth,
      footerInset: kJourneyFooterInset,
      title: l10n.stepNotesAndTiming,
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.roomNotesKey, room: widget.index),
      onBack: () => goBack(context),
      busy: _loading,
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
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : !ready
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.roomNotFoundInRequest,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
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
                  title: l10n.roomNotesTitle(roomInSentence),
                  message: l10n.notesPageMessage,
                ),
                const SizedBox(height: AppSpace.heroGap),
                // كارت للملاحظة، وكارت لميعاد الشغل.
                QuestionsSheet(
                  scrolls: false,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.sectionPad),
                      child: QuestionHead(number: 1, title: l10n.yourNotes),
                    ),
                    const SizedBox(height: AppSpace.headGap),
                    AppTextField(
                      controller: _notes,
                      hint: l10n.roomNotesHint,
                      maxLines: 8,
                    ),
                    const SizedBox(height: AppSpace.sectionPad),
                  ],
                ),
                const SizedBox(height: AppSpace.x3),
                QuestionsSheet(
                  scrolls: false,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.sectionPad),
                      child: QuestionHead(
                          number: 2, title: l10n.finishTimeQuestion),
                    ),
                    const SizedBox(height: AppSpace.headGap),
                    for (final option in _finishTimesAr) ...<Widget>[
                      if (option != _finishTimesAr.first)
                        const SizedBox(height: kJourneyRowGap),
                      AnswerRow(
                        label: _finishTimeLabel(
                            AppLocalizations.of(context), option.$1),
                        picked: _finishTime == option.$1,
                        height: kJourneyRowHeight,
                        multi: false,
                        onTap: () {
                          _ctl.setFinishTime(option.$1);
                          setState(() {});
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpace.sectionPad),
                  ],
                ),
                const SizedBox(height: AppSpace.x3),
                OmranBanner(
                  message: l10n.finishTimeHint,
                  tone: OmranBannerTone.info,
                  iconPaths: OmranIcons.info,
                ),
              ],
            ),
      primary: AppButton(
        label: !ready ? l10n.continueText : l10n.continueReview,
        onPressed: _loading || _journey.save == JourneySave.saving
            ? null
            : _next,
      ),
      secondary: AppButtonSecondary(
        label: l10n.back,
        onPressed: () => goBack(context),
      ),
    );
  }
}
