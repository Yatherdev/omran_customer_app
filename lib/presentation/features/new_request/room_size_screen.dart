// SCREEN: مقاسات الأوضة (خطوة ٤)
// حقول القياس اتنقلت هنا من شاشة الأسئلة زي ما هي: نفس الصفوف، نفس الحفظ.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_skeleton.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'section_content.dart';
import 'section_localization.dart';
import 'journey_steps.dart';
import 'room_question_tiles.dart';
import 'order_steps.dart';
import 'room_localization.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../core/json_num.dart';
import '../../../../l10n/app_localizations.dart';

class RoomSizeScreen extends ConsumerStatefulWidget {
  const RoomSizeScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;
  final int index;

  @override
  ConsumerState<RoomSizeScreen> createState() => _RoomSizeScreenState();
}

class _RoomSizeScreenState extends ConsumerState<RoomSizeScreen> {
  // الكنترولرات للعرض بس (النص اللي العميل بيكتبه). القيم نفسها في الكنترولر.
  final Map<String, TextEditingController> _values =
      <String, TextEditingController>{};

  FieldSource _defaultSource = FieldSource.estimated;
  bool _loading = true;
  String? _error;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);

  String get _roomName => _room.nameAr;

  /// شكل المطبخ: بيغيّر عدد خانات الجدران. بيتحفظ كإجابة في الكتالوج
  /// (`room.kitchen_shape`) زي أي سؤال اختيار.
  String get _shape {
    final picked = _room.answer('room.kitchen_shape');
    return picked.isEmpty ? kShapeStraight : picked.first;
  }

  bool get _isKitchen => _roomName.trim() == kKitchenRoom;

  /// حقول المقاسات: المطبخ ليه حقوله (جدران حسب الشكل، سقف، عمق، رخام)،
  /// وأي أوضة تانية بتقرا حقولها من الكِت زي ما هي.
  List<RoomFieldDef> get _defs => _isKitchen
      ? kitchenSizeFields(_shape)
      : fieldsForRoom(_roomName.trim());

  String _localizedFieldHint(
    AppLocalizations l10n,
    RoomFieldDef field,
    bool isArabic,
  ) {
    if (isArabic) return field.hint;
    return switch (field.key) {
      'room_length' => l10n.measurementRoomLengthHint,
      'room_width' => l10n.measurementRoomWidthHint,
      'wall_length' => l10n.measurementWallLengthHint,
      'depth' => l10n.measurementDepthHint,
      'ceiling' => l10n.measurementCeilingHint,
      _ => l10n.measurementCentimeters,
    };
  }

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    for (final controller in _values.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String key) => _values.putIfAbsent(key, () {
    final controller = TextEditingController();
    controller.addListener(() => _writeField(key));
    return controller;
  });

  /// كل كتابة بتروح للكنترولر — الحفظ عليه هو.
  void _writeField(String key) {
    final text = _controller(key).text;
    _ctl.setField(
      widget.index,
      key,
      num.tryParse(_latin(text)),
      _source(key).name,
    );
  }

  FieldSource _source(String key) {
    final row = _room.fields[key];
    final name = row is Map ? row['source'] : null;
    return FieldSource.values.firstWhere(
      (s) => s.name == name,
      orElse: () => _defaultSource,
    );
  }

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
    if (widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).roomNotInRequest;
      });
      return;
    }
    // بنملا اللي العميل كتبه قبل كده، ولو مفيش، بنحط التقدير المعتمد من الكِت.
    // «جرّب تاني» بعد ما المستخدم كتب: منعيدش التعبئة — كتابته بتفضل.
    if (_values.isEmpty) {
      for (final f in _defs) {
        final row = _room.fields[f.key];
        final stored = row is Map ? asNum(row['value_cm']) : null;
        if (stored != null) {
          _controller(f.key).text = stored.toString();
        } else if (row is Map && row['source'] == 'unknown') {
          // العميل قال «مش عارف»: مفيش تقدير يتكتب مكانه.
          continue;
        } else if (f.defaultCm != null) {
          _controller(f.key).text = f.defaultCm.toString();
          _ctl.setField(
            widget.index,
            f.key,
            f.defaultCm,
            FieldSource.estimated.name,
          );
        }
      }
    }
    setState(() {
      _loading = false;
      _error = null;
    });
  }

  /// حقول الجدران لوحدها، والباقي في كارت تاني.
  List<RoomFieldDef> get _wallDefs =>
      <RoomFieldDef>[for (final f in _defs) if (f.key.startsWith('wall_')) f];

  List<RoomFieldDef> get _restDefs =>
      <RoomFieldDef>[for (final f in _defs) if (!f.key.startsWith('wall_')) f];

  Widget _fieldRow(AppLocalizations l10n, RoomFieldDef f, bool isArabic) =>
      AppMeasurementRow(
        label: fieldLabel(l10n, f.key, f.label),
        hint: _localizedFieldHint(l10n, f, isArabic),
        controller: _controller(f.key),
        source: _source(f.key),
        optional: !f.required,
        onSourceChanged: (s) => _ctl.setField(
          widget.index,
          f.key,
          num.tryParse(_latin(_controller(f.key).text)),
          s.name,
        ),
      );

  /// نفس قاعدة الشاشة المفردة: رقم بين ١٠ و٢٠٠٠، أو سيبها فاضية.
  String? _validate(String text, AppLocalizations l10n) {
    if (text.trim().isEmpty) return null;
    final n = num.tryParse(_latin(text));
    if (n == null || n < 10 || n > 2000) {
      return l10n.measurementValueInvalid;
    }
    return null;
  }

  /// الأرقام بتيجي عربي من الكيبورد، وبنحولها قبل الحفظ.
  String _latin(String text) => text.trim().replaceAllMapped(
    RegExp(r'[٠-٩]'),
    (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
  );

  Future<void> _next() async {
    final l10n = AppLocalizations.of(context);
    String? bad;
    for (final f in _defs) {
      bad = _validate(_controller(f.key).text, l10n);
      if (bad != null) break;
    }
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    // القيم اتكتبت في الكنترولر مع كل حرف. الحفظ في الخلفية والانتقال فوري.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز (روابط صور الأوضة) والشريط شغال.
    await _ctl.prepareStep(
      () => _ctl.warmPhotos(_journey.photosOf(widget.index)),
    );
    if (!mounted) return;
    // بعد المقاسات: الأولويات والميزانية، وبعدها ملاحظات الأوضة.
    pushOnce(context, '/request/${widget.requestId}/budget');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final roomName = localizedRoomName(
      l10n,
      roomKey: _room.roomKey,
      nameAr: _roomName,
      isArabic: isArabic,
    );
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(
      journeyControllerProvider(
        widget.requestId,
      ).select((s) => (s.loaded, s.rooms, s.save == JourneySave.saving)),
    );
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان الحقول سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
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
                  title: l10n.roomMeasurementsTitle(roomName),
                ),
                const SizedBox(height: AppSpace.heroGap),
                // كارت لكل سؤال، زي صفحتي الأسئلة: مصدر المقاسات، وشكل
                // المطبخ، وأطوال الجدران، والارتفاع والعمق والرخام.
                QuestionsSheet(
                  scrolls: false,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.sectionPad),
                      child: QuestionHead(
                        number: 1,
                        title: l10n.measurementsSourceQuestion,
                      ),
                    ),
                    const SizedBox(height: AppSpace.headGap),
                    for (final source in FieldSource.values) ...<Widget>[
                      if (source != FieldSource.values.first)
                        const SizedBox(height: kJourneyRowGap),
                      AnswerRow(
                        label: switch (source) {
                          FieldSource.measured => l10n.haveMeasurements,
                          FieldSource.estimated => l10n.estimatedMeasurements,
                          FieldSource.unknown => l10n.omranMeasures,
                        },
                        picked: _defaultSource == source,
                        height: kJourneyRowHeight,
                        multi: false,
                        onTap: () => setState(() => _defaultSource = source),
                      ),
                    ],
                    const SizedBox(height: AppSpace.sectionPad),
                  ],
                ),
                if (_isKitchen) ...<Widget>[
                  const SizedBox(height: AppSpace.x3),
                  QuestionsSheet(
                    scrolls: false,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.sectionPad),
                        child: QuestionHead(
                            number: 2, title: l10n.shapeQuestion),
                      ),
                      const SizedBox(height: AppSpace.headGap),
                      for (final shape in const <(String, String)>[
                        (kShapeStraight, 'جدار واحد'),
                        (kShapeL, 'حرف L'),
                        (kShapeU, 'حرف U'),
                      ]) ...<Widget>[
                        if (shape.$1 != kShapeStraight)
                          const SizedBox(height: kJourneyRowGap),
                        AnswerRow(
                          label: switch (shape.$1) {
                            kShapeL => l10n.shapeL,
                            kShapeU => l10n.shapeU,
                            _ => l10n.shapeOneWall,
                          },
                          picked: _shape == shape.$1,
                          height: kJourneyRowHeight,
                          multi: false,
                          onTap: () => setState(() {
                            _ctl.setRoomAnswer(widget.index,
                                'room.kitchen_shape', <String>[shape.$1]);
                          }),
                        ),
                      ],
                      const SizedBox(height: AppSpace.sectionPad),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.x3),
                // كارت للجدران، وكارت للارتفاع والعمق.
                QuestionsSheet(
                  scrolls: false,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.sectionPad),
                      child: QuestionHead(
                          number: _isKitchen ? 3 : 2, title: l10n.wallsSection),
                    ),
                    const SizedBox(height: AppSpace.headGap),
                    for (final f in _wallDefs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
                        child: _fieldRow(l10n, f, isArabic),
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
                          number: _isKitchen ? 4 : 3,
                          title: l10n.heightAndDepth),
                    ),
                    const SizedBox(height: AppSpace.headGap),
                    for (final f in _restDefs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.rowGap),
                        child: _fieldRow(l10n, f, isArabic),
                      ),
                    const SizedBox(height: AppSpace.sectionPad),
                  ],
                ),
              ],
            ),
      primary: AppButton(
        label: nextStepLabelFor(
          l10n,
          journeyPlan.nextLabelOf(JourneyPlan.sizeKey, room: widget.index),
        ),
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
