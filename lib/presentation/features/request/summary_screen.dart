// راجع طلبك
// Replaces the old summary. Every row shows the real value and edits only that
// step; nothing blocks submission except zero photos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/nav_guard.dart';
import '../../../core/app_error_reporter.dart';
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
import '../../../widgets/feedback.dart';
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
  /// موديل المسودة الوحيد: الأوض والصور والملاحظات والميزانية من الكنترولر.
  JourneyState get _draft =>
      ref.read(journeyControllerProvider(widget.requestId));
  List<RoomDraft> get _rooms => _draft.rooms;
  List<RequestPhoto> get _photos => _draft.photos;

  /// اسم قسم الطلب — من قسم المسودة نفسه، مش قراءة تانية من السيرفر.
  String _sectionName = '';
  final Map<String, String> _urls = {};
  bool _loading = true;
  bool _submitting = false;
  bool _offline = false;
  String? _error;
  /// عنوان التسليم اللي هيستخدمه submit_request: الافتراضي من
  /// customer_addresses، ولو مفيش area البروفايل.
  String? _address;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // المسودة من الكنترولر — نفس المصدر اللي العدّاد بيقرا منه،
      // فمستحيل الشاشة تعدّ حاجة غير اللي بتعرضها.
      await ref
          .read(journeyControllerProvider(widget.requestId).notifier)
          .ensureRead();
      if (!mounted) return;
      final draft = _draft;
      final photos = draft.photos;
      String sectionName = '';
      try {
        final cats =
            await ref.read(catalogRepositoryProvider).fetchCategories();
        for (final c in cats) {
          if (c.id == draft.categoryId) sectionName = c.nameAr;
        }
      } catch (e) {
        logError('summary_screen._load.categories', e);
      }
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
      } catch (e) {
        // العنوان مش أساسي للمراجعة، بس فشل قراءته لازم يبان في السجل.
        AppErrorReporter.instance.report(
          screen: 'summary_screen',
          operation: 'load_default_address',
          error: e,
        );
        address = null;
      }
      if (!mounted) return;
      setState(() {
        _sectionName = sectionName;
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

  String get _section => _sectionName.isEmpty ? 'طلبك' : _sectionName;

  static const _levelLabels = {
    'economy': 'اقتصادي',
    'balanced': 'متوازن',
    'premium': 'فاخر',
  };

  /// One line per room: how many measurements were filled, which needs were
  /// picked, and the style/level/door answers. Nothing here is a price.
  String _roomDetail(RoomDraft room) {
    final parts = <String>[
      '${arDigits(room.fields.length)} مقاسات',
      if ((room.style ?? '').isNotEmpty) room.style!,
      if (_levelLabels[room.level] != null) _levelLabels[room.level]!,
      if ((room.doors ?? '').isNotEmpty) 'فتح أبواب',
      room.needs.isEmpty ? 'مفيش احتياجات متحددة' : room.needs.join(' · '),
    ];
    return parts.join(' · ');
  }

  /// سطر «ملاحظاتك»: ملاحظات الأوض زي ما العميل كتبها، أو «مفيش ملاحظات».
  /// الملاحظات بقت على كل أوضة، فالسطر بيجمعهم بدل ما يقرا حقل قديم
  /// مبقاش حد بيكتبه.
  String get _notesSummary {
    final notes = <String>[
      for (final room in _rooms)
        if (room.notes.trim().isNotEmpty) room.notes.trim(),
    ];
    if (notes.isEmpty) return 'مفيش ملاحظات';
    final text = notes.join(' · ');
    return text.length <= 80 ? text : '${text.substring(0, 80)}…';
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
  /// العدّاد بنفس عدد خطوات الشريط: خطوة بخطوة، والخطوة بتتحسب جاهزة
  /// بس لما يكون فيها محتوى فعلًا.
  ({int done, int total}) get _readiness =>
      journeyProgress(_draft, journeyPlanOf(ref, widget.requestId));

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // أي تعديل لسه في الـdebounce لازم يتحفظ قبل الإرسال: من غير كده
      // السيرفر بيستلم طلب ناقص والعميل شايف الشاشة «جاهزة».
      final ctl =
          ref.read(journeyControllerProvider(widget.requestId).notifier);
      final saved = await ctl.flush();
      if (!saved) {
        final message =
            ctl.lastError ?? 'مش قادرين نحفظ آخر تعديلاتك. جرّب تاني.';
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _error = message;
        });
        return;
      }
      if (!mounted) return;
      await ref.read(requestRepositoryProvider).submit(widget.requestId);
      if (!mounted) return;
      pushOnce(context, '/request/${widget.requestId}/sent');
    } catch (e) {
      final failure = SubmitRequestException.from(e);
      if (!mounted) return;
      if (failure.alreadySent) {
        pushOnce(context, '/request/${widget.requestId}/sent');
        return;
      }
      setState(() => _error = failure.messageAr);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _edit(String route) => pushOnce(context, '/request/${widget.requestId}/$route');

  /// «ملاحظاتك» بتجمع ملاحظات كل الأوض، فلازم التعديل يوصّل لأي أوضة منهم —
  /// مش لآخر أوضة بس. أوضة واحدة: ندخل عليها على طول. أكتر: نعرض الأوض كلها
  /// بملاحظاتها والعميل يختار اللي عايز يعدّلها.
  Future<void> _editNotes() async {
    if (_rooms.isEmpty) {
      // مفيش أوضة = مفيش خطوة تروحلها. بنقول للعميل بدل زرار ميّت.
      setState(() => _error = 'مفيش أوضة في الطلب لسه، ابدأ من اختيار الأوضة.');
      return;
    }
    if (_rooms.length == 1) {
      _edit('room/0/notes');
      return;
    }
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenPadding, 0, AppSpace.screenPadding, AppSpace.x2),
              child: Text('ملاحظات أي أوضة؟', style: AppText.of(ctx).section),
            ),
            for (var i = 0; i < _rooms.length; i++)
              ListTile(
                title: Text('${arDigits(i + 1)}. ${_rooms[i].nameAr}',
                    style: AppText.of(ctx).bodyMedium),
                subtitle: Text(
                  _rooms[i].notes.trim().isNotEmpty
                      ? _rooms[i].notes.trim()
                      : 'مفيش ملاحظات',
                  style: AppText.of(ctx).caption,
                ),
                trailing: const Icon(Icons.edit_outlined,
                    size: 18, color: AppColors.primary),
                onTap: () => Navigator.of(ctx).pop(i),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) _edit('room/$picked/notes');
  }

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
          : !_draft.loaded || _draft.readFailed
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
                          title: '${arDigits(i + 1)}. ${_rooms[i].nameAr}',
                          detail: _roomDetail(_rooms[i]),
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
                      // الملاحظات بتتكتب في آخر خطوة جوه كل أوضة.
                      onEdit: _editNotes,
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
    final project = _draft.project;
    final band = project.budgetBand;
    if (band != 'undecided') {
      for (final b in kBudgets) {
        if (b.key == band) parts.add(b.label);
      }
    }
    final min = project.budgetMin;
    final max = project.budgetMax;
    if (min is num || max is num) {
      parts.add(
        'من ${min != null ? arDigits(min) : '—'} إلى ${max != null ? arDigits(max) : '—'}',
      );
    }
    return parts.isEmpty ? 'مش متحدد' : parts.join(' · ');
  }
}
