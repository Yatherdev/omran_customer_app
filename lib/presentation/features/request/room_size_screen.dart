// SCREEN: مقاسات الأوضة (خطوة ٤)
// حقول القياس اتنقلت هنا من شاشة الأسئلة زي ما هي: نفس الصفوف، نفس الحفظ.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/nav_guard.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_skeleton.dart';
import 'journey_controller.dart';
import 'section_content.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'room_size_view.dart';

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
          _controller(f.key).text = (row['value_cm'] as num).toString();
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

  OmranMeasureSource _sourceOf(String key) {
    final s = _source(key);
    return switch (s) {
      FieldSource.measured => OmranMeasureSource.measured,
      FieldSource.estimated => OmranMeasureSource.estimated,
      FieldSource.unknown => OmranMeasureSource.missing,
    };
  }

  FieldSource _fieldSource(OmranMeasureSource s) => switch (s) {
        OmranMeasureSource.measured => FieldSource.measured,
        OmranMeasureSource.estimated => FieldSource.estimated,
        OmranMeasureSource.missing => FieldSource.unknown,
      };

  /// «عمران يقيس»: الحقول بتتقفل والطلب بيتسجل إن المقاس عند الورشة.
  void _measureByOmran() {
    setState(() => _defaultSource = FieldSource.unknown);
    for (final f in _defs) {
      _ctl.setField(widget.index, f.key, null, FieldSource.unknown.name);
    }
  }

  /// المساحة التقريبية من الطول × العرض، بترجع null لو ناقص رقم.
  String? get _areaLabel {
    final l = num.tryParse(_latin(_controller('room_length').text));
    final w = num.tryParse(_latin(_controller('room_width').text));
    if (l == null || w == null || l <= 0 || w <= 0) return null;
    final m2 = (l * w) / 10000;
    final text = m2.toStringAsFixed(1).replaceAll('.', '٫');
    return '${toArabicDigits(text)} م²';
  }

  String? _planLabel(String key) {
    final v = num.tryParse(_latin(_controller(key).text));
    if (v == null || v <= 0) return null;
    return '${toArabicDigits(v.toString())} سم';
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
    pushOnce(context, '/request/${widget.requestId}/room/${widget.index}/notes');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(journeyControllerProvider(widget.requestId));
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان الحقول سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    // الفيو بياخد باقي الشاشة بنفسه (قائمة + زرار تحت)، فبنحطه في
    // العمود مباشرة بدل سكرول الشاشة القديم.
    return Column(
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              0,
              AppSpace.screenPadding,
              AppSpace.blockGap,
            ),
            child: OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
          ),
        Expanded(
          child: _loading
              ? const AppSkeletonList(rows: 4)
              : !ready
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpace.screenPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _error ?? 'مش قادرين نقرأ الأوضة',
                            style: AppType.of(context)
                                .caption
                                .copyWith(color: AppColors.danger),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          AppButtonSecondary(
                            label: 'جرّب تاني',
                            onPressed: _read,
                          ),
                        ],
                      ),
                    )
                  : RoomSizeView(
                      intro: 'الحقول اللي بتخص الأوضة دي بس، وكل رقم بيقول '
                          'جاي منين: مقيس ولا تقديري.',
                      fields: [
                        for (final f in _defs)
                          OmranSizeField(
                            id: f.key,
                            label: f.label,
                            controller: _controller(f.key),
                            source: _sourceOf(f.key),
                          ),
                      ],
                      onValueChanged: (field, _) => _writeField(field.id),
                      onSourceChanged: (field, source) => _ctl.setField(
                        widget.index,
                        field.id,
                        num.tryParse(_latin(_controller(field.id).text)),
                        _fieldSource(source).name,
                      ),
                      onMeasureByOmran: _measureByOmran,
                      measureByOmran: _defaultSource == FieldSource.unknown,
                      onDone: _next,
                      doneLabel: 'كمّل لملاحظات $_roomName',
                      areaLabel: _areaLabel,
                      areaNote: 'بتحسب من الطول × العرض',
                      planLengthLabel: _planLabel('room_length'),
                      planWidthLabel: _planLabel('room_width'),
                    ),
        ),
      ],
    );
  }
}
