// راجع طلبك
// Replaces the old summary. Every row shows the real value and edits only that
// step; nothing blocks submission except zero photos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/account_repository.dart';
import '../../../data/auth_repository.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'full_furnishing_journey.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'section_content.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_summary_row.dart';
import '../../../widgets/app_thumb_strip.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  Map<String, dynamic>? _request;
  List<RequestPhoto> _photos = [];
  final Map<String, String> _urls = {};
  bool _loading = true;
  bool _submitting = false;
  bool _offline = false;
  String? _error;
  /// عنوان التسليم اللي هيستخدمه submit_request: الافتراضي من
  /// customer_addresses، ولو مفيش area البروفايل.
  String? _address;

  /// الخامة واللون اللي العميل اختارهم لكل أوضة (request_material_choices).
  /// الربط بصف الأوضة المحفوظ، وترتيب الصفوف هو نفسه ترتيب الأوض في الطلب.
  final Map<String, String> _materialByRoom = <String, String>{};
  List<String> _roomRowIds = const <String>[];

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
      // التوقيع بالتوازي: صورة واحدة بتفشل متسقطش الشاشة — بتتخطى
      // وباقي الصور بتظهر بلينكاتها.
      final catalog = ref.read(catalogRepositoryProvider);
      final signed = await Future.wait(<Future<MapEntry<String, String>?>>[
        for (final p in photos)
          catalog
              .signedUrl('request-media', p.storagePath)
              .then<MapEntry<String, String>?>(
                (url) => MapEntry<String, String>(p.id, url),
              )
              .catchError((_) => null),
      ]);
      final urls = <String, String>{
        for (final e in signed)
          if (e != null) e.key: e.value,
      };
      // الخامة المختارة لكل أوضة — قراءة مستقلة، وفشلها ميكسرش الملخص.
      await _readMaterials(repo);
      // العنوان المحفوظ للتسليم — فشله ميكسرش الملخص.
      String? address;
      try {
        final addresses =
            await ref.read(accountRepositoryProvider).fetchAddresses();
        final a = addresses.where((x) => x.isDefault).firstOrNull ??
            (addresses.isEmpty ? null : addresses.first);
        if (a != null) {
          address = [a.city, a.street, a.landmark ?? '']
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .join('، ');
        }
      } catch (_) {
        address = null;
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _photos = photos;
        _urls
          ..clear()
          ..addAll(urls);
        _address = address;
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

  /// خامة كل أوضة: بنقرا اختيارات الطلب وبنحوّل معرّفاتها لأسماء من
  /// الكتالوج، عشان السطر يبان للعميل بكلامه مش بمعرّفات.
  Future<void> _readMaterials(RequestRepository repo) async {
    _materialByRoom.clear();
    _roomRowIds = const <String>[];
    try {
      final choices = await repo.fetchMaterialChoices(widget.requestId);
      if (choices.isEmpty) return;
      final rows = await repo.fetchRoomRows(widget.requestId);
      final catalog = await repo.fetchMaterialCatalog();
      final makers = <String, String>{for (final m in catalog) m.id: m.name};
      final colors = <String, String>{
        for (final m in catalog)
          for (final c in m.colors)
            c.id: c.nameAr.isEmpty ? c.code : c.nameAr,
      };
      for (final c in choices) {
        final roomId = c['room_id'];
        if (roomId is! String) continue;
        final maker = makers[c['manufacturer_id']];
        final color = colors[c['color_id']];
        final parts = <String>[
          if (maker != null) 'خامة $maker',
          if (color != null) color,
          if (c['sample_requested'] == true) 'طلب عينة',
        ];
        if (parts.isNotEmpty) _materialByRoom[roomId] = parts.join(' · ');
      }
      _roomRowIds = <String>[for (final r in rows) r['id'] as String];
    } catch (e) {
      logError('summary_screen._readMaterials', e);
    }
  }

  String get _section {
    final raw = _request?['categories'];
    final c = raw is Map ? Map<String, dynamic>.from(raw) : null;
    return (c?['name_ar'] as String?) ?? 'طلبك';
  }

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
  /// picked, the style/level/door answers, and the material picked for it.
  /// Nothing here is a price.
  String _roomDetail(int index, Map<String, dynamic> room) {
    final fields = (room['fields'] as Map?) ?? const {};
    final needs = (room['needs'] as List?) ?? const [];
    final material =
        index < _roomRowIds.length ? _materialByRoom[_roomRowIds[index]] : null;
    final parts = <String>[
      '${arDigits(fields.length)} مقاسات',
      if ((room['style'] as String?)?.isNotEmpty == true) room['style'] as String,
      if (_levelLabels[room['level']] != null) _levelLabels[room['level']]!,
      if ((room['door_swing'] as String?)?.isNotEmpty == true) 'فتح أبواب',
      needs.isEmpty ? 'مفيش احتياجات متحددة' : needs.join(' · '),
      if (material != null && material.isNotEmpty) material,
    ];
    return parts.join(' · ');
  }

  /// سطر «ملاحظاتك»: نص الملاحظات اللي العميل كتبه، أو «مفيش ملاحظات».
  String get _notesSummary {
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

  /// «X من Y جاهزة»: من الكنترولر، اللي بيعد اللي اتحفظ فعلًا
  /// (صور + مكان + إجابات + مقاسات لكل أوضة، والأولويات على الطلب).
  ({int done, int total}) get _readiness =>
      ref.read(journeyControllerProvider(widget.requestId)).readiness;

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
        const FullFurnishingState();
    context.go('/request/new/rooms');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(journeyControllerProvider(widget.requestId));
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
                                  style: AppType.of(context).hero,
                                ),
                              ),
                              AppPill(label: _section),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            ready.done == ready.total ? 'كل حاجة جاهزة' : 'تقدر ترسل برضه',
                            style: AppType.of(context).tiny.copyWith(color: AppColors.ink2),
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
                          detail: _roomDetail(i, _rooms[i]),
                          // تعديل الأوضة بيفتح أول خطوة فيها (الصور)،
                          // مش الأسئلة في النص.
                          onEdit: () => _edit('room/$i/camera'),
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
                    AppSummaryRow(
                      title: 'الميزانية',
                      detail: _budgetSummary(),
                      onEdit: () => _edit('budget'),
                    ),
                    const AppDivider(),
                    AppSummaryRow(
                      title: 'ملاحظاتك',
                      detail: _notesSummary,
                      onEdit: () => _edit('notes'),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    // «هيتبعت على» + تغيير: submit_request بيكتب
                    // area_text من العنوان الافتراضي المحفوظ.
                    Builder(builder: (context) {
                      final profileArea = (ref
                                  .watch(profileProvider)
                                  .valueOrNull?['area'] as String?)
                              ?.trim() ??
                          '';
                      final shown = (_address?.isNotEmpty == true
                              ? _address!
                              : profileArea)
                          .trim();
                      if (shown.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'هيتبعت على: $shown',
                            style: AppType.of(context)
                                .caption
                                .copyWith(color: AppColors.ink2),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () async {
                                await context.push('/account/addresses');
                                if (context.mounted) _load();
                              },
                              child: const Text('تغيير'),
                            ),
                          ),
                          const SizedBox(height: AppSpace.x2),
                        ],
                      );
                    }),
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
