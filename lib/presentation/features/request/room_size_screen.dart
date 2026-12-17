// SCREEN: مقاسات الأوضة (خطوة ٤)
// حقول القياس اتنقلت هنا من شاشة الأسئلة زي ما هي: نفس الصفوف، نفس الحفظ.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_segmented.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'section_content.dart';
import '../../../core/error_log.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';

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
  final Map<String, TextEditingController> _values =
      <String, TextEditingController>{};
  final Map<String, FieldSource> _sources = <String, FieldSource>{};

  RoomLoad? _load;
  FieldSource _defaultSource = FieldSource.estimated;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  String get _roomName => _load?.name ?? '';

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

  TextEditingController _controller(String key) =>
      _values.putIfAbsent(key, TextEditingController.new);

  FieldSource _source(String key) => _sources[key] ?? _defaultSource;

  Future<void> _read() async {
    Map<String, dynamic>? request;
    try {
      request = await ref.read(roomRequestProvider(widget.requestId).future);
    } catch (e) {
      logError('room_size_screen._read', e);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = failureFrom(e, operation: 'room_size_screen._read').message;
      });
      return;
    }
    final load = roomLoadFromRequest(
      request,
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
    // بنملا اللي العميل كتبه قبل كده، ولو مفيش، بنحط التقدير المعتمد من الكِت.
    // «جرّب تاني» بعد ما المستخدم كتب: منعيدش التعبئة — كتابته بتفضل.
    if (_values.isEmpty) {
      final saved = (load.room['fields'] as Map?) ?? const <String, dynamic>{};
      for (final f in _defs) {
        final row = saved[f.key];
        if (row is Map) {
          final value = row['value_cm'];
          if (value is num) _controller(f.key).text = value.toString();
          final source = row['source'];
          if (source is String) {
            _sources[f.key] = FieldSource.values.firstWhere(
              (s) => s.name == source,
              orElse: () => FieldSource.estimated,
            );
          }
        } else if (f.defaultCm != null) {
          _controller(f.key).text = f.defaultCm.toString();
          _sources[f.key] = FieldSource.estimated;
        }
      }
    }
    setState(() {
      _load = load;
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
    final load = _load;
    if (load == null || !load.ok) return;
    String? bad;
    for (final f in _defs) {
      bad = _validate(_controller(f.key).text);
      if (bad != null) break;
    }
    if (bad != null) {
      setState(() => _error = bad);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final room = Map<String, dynamic>.from(load.room);
      room['fields'] = <String, dynamic>{
        for (final f in _defs)
          f.key: <String, dynamic>{
            'label': f.label,
            'value_cm': num.tryParse(_latin(_controller(f.key).text)),
            'source': _source(f.key).name,
          },
      };
      await saveRoom(
        ref.read(requestRepositoryProvider),
        widget.requestId,
        widget.index,
        room,
      );
      ref.invalidate(roomRequestProvider(widget.requestId));
      if (!mounted) return;
      setState(() => _saving = true);
      await ref.read(roomRequestProvider(widget.requestId).future);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/room/${widget.index}/notes');
    } catch (e) {
      logError('room_size_screen._next', e);
      if (mounted) setState(() => _error = 'المقاسات ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = _load;
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان الحقول سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = load != null && load.ok;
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
                              setState(() => _sources[f.key] = s),
                        ),
                      ),
                    const AppSectionLabel('الوحدة: سم'),
                  ],
                ),
      primary: AppButton(
        label: 'كمّل لملاحظات $_roomName',
        onPressed: _loading || _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}
