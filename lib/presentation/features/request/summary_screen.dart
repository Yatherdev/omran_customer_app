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
import 'full_furnishing_journey.dart';
import 'journey_steps.dart';
import 'section_content.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_summary_row.dart';
import '../../../widgets/app_thumb_strip.dart';
import '../../../core/error_log.dart';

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
    } catch (e) {
      logError('summary_screen._load', e);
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

  /// «أخرى»: صور + ملاحظات بس — مفيش مقاسات ولا ميزانية في الطلب ده.
  bool get _simple => isSimpleRequest(_request);

  /// One line per room: how many measurements were filled, which needs were
  /// picked, and the style/level/door answers. Nothing here is a price.
  String _roomDetail(Map<String, dynamic> room, int index) {
    // «أخرى» مالوش مقاسات ولا أسئلة، فالسطر بيقول اللي الطلب بيطلبه فعلاً:
    // عدد صور الأوضة.
    if (_simple) {
      final n = _photos.where((p) => p.roomIndex == index).length;
      return n == 0 ? 'لسه مفيش صور' : '${arDigits(n)} صور';
    }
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

  /// سطر «ملاحظاتك»: نص الملاحظات اللي العميل كتبه، أو «مفيش ملاحظات».
  String get _notesSummary {
    if (_simple) {
      // ملاحظات «أخرى» بتتكتب على الأوضة، مش على الطلب.
      final rooms = _rooms;
      final roomNotes =
          rooms.isEmpty ? '' : ((rooms.first['notes'] as String?) ?? '').trim();
      if (roomNotes.isEmpty) return 'مفيش ملاحظات';
      return roomNotes.length <= 80
          ? roomNotes
          : '${roomNotes.substring(0, 80)}…';
    }
    final notes = (_request?['notes'] as String?)?.trim() ?? '';
    if (notes.isEmpty) return 'مفيش ملاحظات';
    return notes.length <= 80 ? notes : '${notes.substring(0, 80)}…';
  }

  /// الأوضة اللي «+» في شريط الصور بيفتح كاميرتها: الأوضة اللي آخر صورة
  /// لها، ولو مفيش صور أو مفيش أوض، أوضة ٠. الشريط نفسه واحد زي التصميم.
  int get _photoRoom {
    if (_photos.isEmpty || _rooms.isEmpty) return 0;
    final last = _photos.last.roomIndex;
    return last < 0 || last >= _rooms.length ? 0 : last;
  }

  /// {n} of {m}: photos, notes, place, each required field, level, needs.
  ({int done, int total}) get _readiness {
    // المقاسات في طلب الأوضة الواحدة في request_field_values، وفي الفرش
    // الكامل جوه كل أوضة — العدّاد بيقرا الاتنين.
    final fields = _fields;
    final rooms = _rooms;
    // «أخرى»: الطلب كله صور + ملاحظات، فالعدّاد على قدّ اللي بيتطلب فعلاً.
    if (_simple) {
      var doneSimple = 0;
      if (_photos.isNotEmpty) doneSimple++;
      final hasNotes = _notes > 0 ||
          rooms.any(
            (room) => ((room['notes'] as String?) ?? '').trim().isNotEmpty,
          );
      if (hasNotes) doneSimple++;
      return (done: doneSimple, total: 2);
    }
    final total = 2 +
        (rooms.isEmpty ? fields.length : _roomFieldCount(rooms)) +
        2;
    var done = 0;
    if (_photos.isNotEmpty) done++;
    if (_notes > 0) done++;
    if (rooms.isEmpty) {
      done += fields.values.where((v) => (v as Map)['value_cm'] != null).length;
    } else {
      for (final room in rooms) {
        final rf = (room['fields'] as Map?) ?? const <String, dynamic>{};
        done += rf.values.where((v) => v is Map && v['value_cm'] != null).length;
      }
    }
    // جاهزية المكان بقت على الأوضة (request_rooms / حمولة الأوضة). قيمة
    // الطلب القديمة لسه بتتحسب للطلبات اللي اتكتبت قبل الميجريشن.
    final requestReady = _request?['place_ready'] as String?;
    final anyRoomReady = rooms.any((room) {
      final v = room['place_ready'];
      return v is String && v.isNotEmpty;
    });
    if (requestReady != null || anyRoomReady) done++;
    // المستوى بيتكتب على الطلب في وضع الأوضة الواحدة، وجوه الأوضة في الفرش.
    if ((_request?['level'] as String?) != null ||
        (rooms.isNotEmpty && rooms.first['level'] != null)) {
      done++;
    }
    return (done: done, total: total);
  }

  int _roomFieldCount(List<Map<String, dynamic>> rooms) {
    var n = 0;
    for (final room in rooms) {
      n += ((room['fields'] as Map?) ?? const <String, dynamic>{}).length;
    }
    return n;
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(requestRepositoryProvider).submit(widget.requestId);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/sent');
    } catch (e) {
      final failure = SubmitRequestException.from(e);
      if (!mounted) return;
      if (failure.alreadySent) {
        context.push('/request/${widget.requestId}/sent');
        return;
      }
      setState(() => _error = failure.messageAr);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _edit(String route) => context.push('/request/${widget.requestId}/$route');

  /// مفيش طلب لسه: نفس مدخل «ابدأ طلب جديد»، اختيار الأوضة الأول وبعدها
  /// الصور، عشان الشريط يمشي من أول خطوة وميرجعش لورا.
  void _startSingle() {
    ref.read(fullFurnishingProvider.notifier).state =
        const FullFurnishingState(mode: OrderJourneyMode.single);
    context.go('/request/new/rooms');
  }

  @override
  Widget build(BuildContext context) {
    final ready = _readiness;
    final plan = journeyPlanOf(ref, widget.requestId);
    return AppFlowScaffold(
      title: 'راجع طلبك',
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.reviewKey),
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
                  onAction: _startSingle,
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
                          detail: _roomDetail(_rooms[i], i),
                          onEdit: () => _edit(
                              _simple ? 'room/$i/notes' : 'room/$i/questions'),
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
                        AppAddThumb(
                          onTap: () => _edit('room/$_photoRoom/camera'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x4),
                    // كل طلب ليه أوضة واحدة على الأقل — صفوف الفلو القديم
                    // («التصميم/المكان/المقاسات/الخامات/الاحتياجات») اتشالت.
                    // «أخرى» مالوش ميزانية في مساره، فالصف مش بيتعرض.
                    if (!_simple) ...[
                      AppSummaryRow(
                        title: 'الميزانية',
                        detail: _budgetSummary(),
                        onEdit: () => _edit('budget'),
                      ),
                      const AppDivider(),
                    ],
                    AppSummaryRow(
                      title: 'ملاحظاتك',
                      detail: _notesSummary,
                      onEdit: () => _edit(_simple ? 'room/0/notes' : 'notes'),
                    ),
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
