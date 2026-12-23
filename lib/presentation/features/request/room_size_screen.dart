// SCREEN: مقاسات الأوضة (خطوة ٤)
// حقول القياس اتنقلت هنا من شاشة الأسئلة زي ما هي: نفس الصفوف، نفس الحفظ.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav_guard.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_segmented.dart';
import '../../../widgets/app_skeleton.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'section_content.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../core/json_num.dart';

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

  List<RoomFieldDef> get _defs => fieldsForRoom(_roomName.trim());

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
        _error = state.error ?? 'مش قادرين نقرا الطلب، جرّب تاني.';
      });
      return;
    }
    if (widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = 'الأوضة مش موجودة في الطلب';
      });
      return;
    }
    // بنملا اللي العميل كتبه قبل كده، ولو مفيش، بنحط التقدير المعتمد من الكِت.
    // «جرّب تاني» بعد ما المستخدم كتب: منعيدش التعبئة — كتابته بتفضل.
    if (_values.isEmpty) {
      for (final f in _defs) {
        final row = _room.fields[f.key];
        if (row is Map && row['value_cm'] is num) {
          _controller(f.key).text = asNum(row['value_cm'])!.toString();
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

  /// نفس قاعدة الشاشة المفردة: رقم بين ١٠ و٢٠٠٠، أو سيبها فاضية.
  String? _validate(String text) {
    if (text.trim().isEmpty) return null;
    final n = num.tryParse(_latin(text));
    if (n == null) return 'الرقم مش منطقي، راجع المقاس';
    if (n < 10 || n > 2000) return 'الرقم مش منطقي، راجع المقاس';
    return null;
  }

  /// الأرقام بتيجي عربي من الكيبورد، وبنحولها قبل الحفظ.
  String _latin(String text) => text.trim().replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
      );

  Future<void> _next() async {
    String? bad;
    for (final f in _defs) {
      bad = _validate(_controller(f.key).text);
      if (bad != null) break;
    }
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    // القيم اتكتبت في الكنترولر مع كل حرف. الحفظ في الخلفية والانتقال فوري.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز (روابط صور الأوضة) والشريط شغال.
    await _ctl.prepareStep(() => _ctl.warmPhotos(_journey.photosOf(widget.index)));
    if (!mounted) return;
    pushOnce(context, '/request/${widget.requestId}/room/${widget.index}/notes');
  }

  @override
  Widget build(BuildContext context) {
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.loaded, s.rooms, s.save == JourneySave.saving)));
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان الحقول سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    return AppFlowBody(
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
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
                      _error ?? 'مش قادرين نقرأ الأوضة',
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted)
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
                    AppHero(
                      title: 'مقاسات $_roomName',
                      message:
                          'الحقول اللي بتخص الأوضة دي بس، وكل رقم بيقول جاي منين: مقيس ولا تقديري.',
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppSegmented(
                      labels: const <String>[
                        'عندي المقاسات',
                        'تقديري',
                        'عمران يقيس'
                      ],
                      selectedIndex: switch (_defaultSource) {
                        FieldSource.measured => 0,
                        FieldSource.estimated => 1,
                        FieldSource.unknown => 2,
                      },
                      onChanged: (i) => setState(() {
                        _defaultSource = switch (i) {
                          0 => FieldSource.measured,
                          1 => FieldSource.estimated,
                          _ => FieldSource.unknown,
                        };
                      }),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    for (final f in _defs)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpace.blockGap),
                        child: AppMeasurementRow(
                          label: f.label,
                          hint: f.hint,
                          controller: _controller(f.key),
                          source: _source(f.key),
                          optional: !f.required,
                          onSourceChanged: (s) =>
                              _ctl.setField(
                                widget.index,
                                f.key,
                                num.tryParse(_latin(_controller(f.key).text)),
                                s.name,
                              ),
                        ),
                      ),
                    const AppSectionLabel('الوحدة: سم'),
                  ],
                ),
      primary: AppButton(
        label: 'كمّل لملاحظات $_roomName',
        onPressed: _loading || _journey.save == JourneySave.saving
            ? null
            : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}
