// SCREEN 8 — راجع طلبك
// Replaces the old summary. Every row shows the real value and edits only that
// step; nothing blocks submission except zero photos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import 'section_content.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_summary_row.dart';
import '../../../widgets/app_thumb_strip.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  Map<String, dynamic>? _request;
  List<RequestPhoto> _photos = [];
  List<Map<String, dynamic>> _fieldRows = [];
  final Map<String, String> _urls = {};
  bool _loading = true;
  bool _submitting = false;
  bool _offline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(requestRepositoryProvider);
      final request = await repo.fetchRequest(widget.requestId);
      final photos = await repo.fetchPhotos(widget.requestId);
      final fieldRows = await repo.fetchFieldValues(widget.requestId);
      final urls = <String, String>{};
      for (final p in photos) {
        urls[p.id] = await ref.read(catalogRepositoryProvider).signedUrl('request-media', p.storagePath);
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _photos = photos;
        _fieldRows = fieldRows;
        _urls
          ..clear()
          ..addAll(urls);
        _loading = false;
        _offline = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل الملخص';
        });
      }
    }
  }

  String get _section {
    final c = _request?['categories'] as Map<String, dynamic>?;
    return (c?['name_ar'] as String?) ?? 'طلبك';
  }

  Map<String, dynamic> get _fields => {
        for (final r in _fieldRows)
          r['field_key'] as String: {
            'label': r['label_ar'],
            'value_cm': r['value_cm'],
            'source': r['source'],
          },
      };

  int get _notes => _photos.where((p) => (p.note ?? '').isNotEmpty).length;

  List<Map<String, dynamic>> get _rooms =>
      ((_request?['rooms'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  static const _levelLabels = {
    'economy': 'اقتصادي',
    'balanced': 'متوازن',
    'premium': 'فاخر',
  };

  /// One line per room: how many measurements were filled, which needs were
  /// picked, and the style/level/door answers. Nothing here is a price.
  String _roomDetail(Map<String, dynamic> room) {
    final fields = (room['fields'] as Map?) ?? const {};
    final needs = (room['needs'] as List?) ?? const [];
    final parts = <String>[
      '${arDigits(fields.length)} مقاسات',
      if ((room['style'] as String?)?.isNotEmpty == true) room['style'] as String,
      if (_levelLabels[room['level']] != null) _levelLabels[room['level']]!,
      if ((room['door_swing'] as String?)?.isNotEmpty == true) 'فتح أبواب',
      needs.isEmpty ? 'مفيش احتياجات متحددة' : needs.join(' · '),
    ];
    return parts.join(' · ');
  }

  /// {n} of {m}: photos, notes, place, each required field, level, needs.
  ({int done, int total}) get _readiness {
    final fields = _fields;
    final total = 2 + fields.length + 2;
    var done = 0;
    if (_photos.isNotEmpty) done++;
    if (_notes > 0) done++;
    done += fields.values.where((v) => (v as Map)['value_cm'] != null).length;
    if ((_request?['place_ready'] as String?) != null) done++;
    if ((_request?['level'] as String?) != null) done++;
    return (done: done, total: total);
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(requestRepositoryProvider).submit(widget.requestId);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/sent');
    } catch (_) {
      if (mounted) setState(() => _error = 'الإرسال مافيش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _edit(String route) => context.push('/request/${widget.requestId}/$route');

  @override
  Widget build(BuildContext context) {
    final ready = _readiness;
    return AppFlowScaffold(
      title: 'راجع طلبك',
      steps: OrderSteps.single, step: 4,
      onBack: () => context.pop(),
      busy: _submitting,
      banner: _offline
          ? const AppBanner(
              message: 'مش متصل — الإرسال محتاج نت',
              tone: AppBannerTone.warning,
              iconPaths: OmranIcons.alert,
            )
          : _error == null
              ? null
              : AppBanner(
                  message: _error!,
                  tone: AppBannerTone.danger,
                  iconPaths: OmranIcons.alert,
                  actionLabel: 'جرّب تاني',
                  onAction: () {
                    setState(() => _error = null);
                    _load();
                  },
                ),
      body: _loading
          ? const AppSkeletonList(rows: 5)
          : _request == null
              ? AppEmptyState(
                  title: 'مفيش طلب لسه',
                  message: 'ابدأ بصورة، وبعدها الملخص بيتكوّن لوحده.',
                  actionLabel: 'ابدأ من الصور',
                  onAction: () => context.go('/request/new/photos'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${arDigits(ready.done)} من ${arDigits(ready.total)} جاهزة',
                                  style: AppType.hero,
                                ),
                              ),
                              AppPill(label: _section),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            ready.done == ready.total ? 'كل حاجة جاهزة' : 'تقدر ترسل برضه',
                            style: AppType.tiny.copyWith(color: AppColors.ink2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    if (_rooms.isNotEmpty) ...[
                      const AppSectionLabel('الأوض'),
                      const SizedBox(height: AppSpace.x2),
                      for (var i = 0; i < _rooms.length; i++) ...[
                        AppSummaryRow(
                          title: '${arDigits(i + 1)}. ${_rooms[i]['name_ar'] ?? ''}',
                          detail: _roomDetail(_rooms[i]),
                          onEdit: () => _edit('room/$i/questions'),
                        ),
                        const AppDivider(),
                      ],
                      const SizedBox(height: AppSpace.x4),
                    ],
                    const AppSectionLabel('الصور'),
                    const SizedBox(height: AppSpace.x2),
                    AppThumbStrip(
                      children: [
                        for (var i = 0; i < _photos.length; i++)
                          AppThumb(number: i + 1, imageUrl: _urls[_photos[i].id]),
                        AppAddThumb(onTap: () => _edit('photos')),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x4),
                    if (_rooms.isEmpty) ...[
                      AppSummaryRow(
                        title: 'التصميم',
                        detail: '${arDigits(_photos.length)} صور · ${arDigits(_notes)} ملاحظات',
                        onEdit: () => _edit('photo-notes'),
                      ),
                      AppDivider(),
                      AppSummaryRow(
                        title: 'المكان',
                        detail: switch (_request?['place_ready']) {
                          'ready' => 'جاهز للتصنيع',
                          'finishing' => 'لسه تحت التشطيب',
                          _ => 'مش متحدد',
                        },
                        onEdit: () => _edit('place'),
                      ),
                      AppDivider(),
                      AppSummaryRow(
                        title: 'المقاسات',
                        detail: _fieldsSummary(),
                        onEdit: () => _edit('fields'),
                      ),
                      AppDivider(),
                      AppSummaryRow(
                        title: 'الخامات',
                        detail: switch (_request?['level']) {
                          'economy' => 'اقتصادي',
                          'balanced' => 'متوازن',
                          'premium' => 'فاخر',
                          'recommend' => 'رشّح لي الأنسب',
                          _ => 'مش متحدد',
                        },
                        onEdit: () => _edit('level'),
                      ),
                      AppDivider(),
                      AppSummaryRow(
                        title: 'الاحتياجات',
                        detail: ((_request?['needs'] as List?) ?? const []).join(' · ').isEmpty
                            ? 'مش متحدد'
                            : ((_request?['needs'] as List).join(' · ')),
                        onEdit: () => _edit('needs'),
                      ),
                    ] else ...[
                      AppSummaryRow(
                        title: 'الميزانية',
                        detail: _budgetSummary(),
                        onEdit: () => _edit('budget'),
                      ),
                    ],
                    const SizedBox(height: AppSpace.x4),
                    const AppBanner(
                      message: 'مفيش سعر هنا. العرض بيطلع بعد المراجعة الفنية، ببنود واضحة وإجمالي واحد.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: 'إرسال الطلب إلى عمران',
        onPressed: _photos.isEmpty || _submitting || _offline ? null : _submit,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع للتعديل',
        onPressed: () => context.pop(),
      ),
    );
  }

  String _fieldsSummary() {
    final fields = _fields;
    if (fields.isEmpty) return 'مش متحدد';
    final parts = <String>[];
    fields.forEach((key, value) {
      final map = value as Map<String, dynamic>;
      final label = (map['label'] as String?) ?? key;
      final v = map['value_cm'];
      parts.add('$label ${v == null ? '—' : arDigits(v as Object)}');
    });
    return parts.take(3).join(' · ');
  }

  /// سطر الميزانية لطلبات الفرش الكامل: الشريحة أو المبلغ اللي العميل كتبه.
  String _budgetSummary() {
    final parts = <String>[];
    final band = _request?['budget_band'] as String?;
    if (band != null && band != 'undecided') {
      for (final b in kBudgets) {
        if (b.key == band) parts.add(b.label);
      }
    }
    final min = _request?['budget_min'];
    final max = _request?['budget_max'];
    if (min is num || max is num) {
      parts.add(
        'من ${min is num ? arDigits(min) : '—'} إلى ${max is num ? arDigits(max) : '—'}',
      );
    }
    return parts.isEmpty ? 'مش متحدد' : parts.join(' · ');
  }
}
