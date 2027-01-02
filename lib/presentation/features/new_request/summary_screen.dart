// راجع طلبك
// Replaces the old summary. Every row shows the real value and edits only that
// step; nothing blocks submission except zero photos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/nav_guard.dart';
import '../../../data/auth_repository.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'room_localization.dart';
import 'section_localization.dart';
import 'summary_logic.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_summary_row.dart';
import '../../../widgets/app_thumb_strip.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/omran_dialogs.dart';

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

  /// معرّف القسم الثابت (kitchen, dressing, …): بيه يتعرف الاسم الإنجليزي.
  String _sectionId = '';
  final Map<String, String> _urls = {};
  bool _loading = true;
  bool _submitting = false;
  bool _offline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // بيانات الرحلة في الكنترولر خلاص: الشاشة بتفتح مليانة على طول،
    // ومفيش فريم فاضي قبل ما القراءة ترجع.
    _loading = !ref.read(journeyControllerProvider(widget.requestId)).loaded;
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
      String sectionId = '';
      try {
        // الكتالوج متقري قبل كده في الرحلة — بنقراه من الكاش.
        final cats = await ref.read(categoriesProvider.future);
        for (final c in cats) {
          if (c.id == draft.categoryId) sectionName = c.nameAr;
        }
        sectionId = draft.categoryId;
      } catch (e) {
        // قراءة فاشلة مابتتحفظش: بنبطّلها عشان المحاولة الجاية تقرا تاني.
        ref.invalidate(categoriesProvider);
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
      // التسليم من «بياناتي»: مساحة العنوان اللي اتسجلت وقت التسجيل.
      // مفيش جدول عناوين منفصل — submit_request بياخد مساحة البروفايل.

      if (!mounted) return;
      setState(() {
        _sectionName = sectionName;
        _sectionId = sectionId;
        _urls
          ..clear()
          ..addAll(urls);
        _loading = false;
        _offline = false;
      });
    } catch (e) {
      logError('summary_screen._load', e);
      final l10n = AppLocalizations.of(context);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = l10n.weCouldnTLoad3;
        });
      }
    }
  }

  String _sectionOf(AppLocalizations l10n) {
    if (_sectionName.isEmpty) return l10n.yourRequest;
    final isArabic = l10n.localeName != 'en';
    final bySection = localizedSectionName(
      sectionId: _sectionId,
      nameAr: _sectionName,
      isArabic: isArabic,
    );
    // اسم القسم ممكن يوصل من غير مُعرّفه (الطلب بيتبني من الأوضة)، وقتها
    // بنجيب الاسم المترجم من اسم الأوضة نفسه بدل ما يفضل عربي في الإنجليزي.
    if (isArabic || bySection != _sectionName) return bySection;
    return localizedRoomNameFromArabic(l10n, _sectionName, isArabic: false);
  }

  /// اسم الأوضة بلغة العميل: القيمة العربي هي المفتاح، والاسم المترجم للعرض.
  String _roomName(AppLocalizations l10n, int index) => localizedRoomName(
        l10n,
        roomKey: _rooms[index].roomKey,
        nameAr: _rooms[index].nameAr,
        isArabic: l10n.localeName != 'en',
      );

  /// «X من Y جاهزة»: من الكنترولر، اللي بيعد اللي اتحفظ فعلًا
  /// (صور + مكان + إجابات + مقاسات لكل أوضة، والأولويات على الطلب).
  /// العدّاد بنفس عدد خطوات الشريط: خطوة بخطوة، والخطوة بتتحسب جاهزة
  /// بس لما يكون فيها محتوى فعلًا.
  ({int done, int total}) get _readiness =>
      journeyProgress(_draft, journeyPlan);

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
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
            ctl.lastError ?? l10n.weCouldnTSave;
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
      // فشل الشبكة بيشغّل بانر «مفيش نت» بدل رسالة عامة.
      setState(() {
        _error = failure.messageFor(
          isArabic: AppLocalizations.of(context).localeName != 'en',
        );
        _offline = failureFrom(e).kind == AppFailureKind.offline;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _edit(String route) => pushOnce(context, '/request/${widget.requestId}/$route');

  /// سطر الملاحظات: ملاحظة الأوضة، ومعاها «محتاج الشغل» لو اتحدد.
  String _notesDetail(AppLocalizations l10n) {
    final notes = notesSummary(l10n, _rooms);
    final timing = finishTimeLabel(l10n, _draft.project.finishTime);
    return timing == null ? notes : '$notes · ${l10n.finishTimeQuestion} $timing';
  }

  /// «ملاحظاتك» بتجمع ملاحظات كل الأوض، فلازم التعديل يوصّل لأي أوضة منهم —
  /// مش لآخر أوضة بس. أوضة واحدة: ندخل عليها على طول. أكتر: نعرض الأوض كلها
  /// بملاحظاتها والعميل يختار اللي عايز يعدّلها.
  Future<void> _editNotes() async {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    if (_rooms.isEmpty) {
      // مفيش أوضة = مفيش خطوة تروحلها. بنقول للعميل بدل زرار ميّت.
      setState(() => _error = l10n.thereSNoRoom);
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
              padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.screenPadding, 0, AppSpace.screenPadding, AppSpace.x2),
              child: Text(l10n.anyNotesRoom, style: AppText.of(ctx).sectionTitle.copyWith(color: AppColors.heading)),
            ),
            for (var i = 0; i < _rooms.length; i++)
              ListTile(
                title: Text('${f.digits(i + 1)}. ${_roomName(AppLocalizations.of(ctx), i)}',
                    style: AppText.of(ctx).body.copyWith(color: AppColors.body)),
                subtitle: Text(
                  _rooms[i].notes.trim().isNotEmpty
                      ? _rooms[i].notes.trim()
                      : l10n.noNotes,
                  style: AppText.of(ctx).caption.copyWith(color: AppColors.muted),
                ),
                trailing: const Icon(Icons.edit_outlined,
                    size: AppIconSize.base, color: AppColors.primary),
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
    ref.invalidate(journeyControllerProvider('new'));
    context.go('/request/new/rooms');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.loaded, s.readFailed, s.rooms, s.photos, s.project)));
    final ready = _readiness;
    final plan = journeyPlan;
    return AppFlowScaffold(
      contentMaxWidth: kJourneyContentMaxWidth,
      footerInset: kJourneyFooterInset,
      title: l10n.reviewRequest,
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.reviewKey),
      onBack: () => context.pop(),
      busy: _submitting,
      banner: _offline
          ? OmranBanner(
              message: l10n.offlineSendingNeedsConnection,
              tone: OmranBannerTone.warning,
              iconPaths: OmranIcons.alert,
            )
          : _error == null
              ? null
              : OmranBanner(
                  message: _error!,
                  tone: OmranBannerTone.danger,
                  iconPaths: OmranIcons.alert,
                  actionLabel: l10n.retry,
                  onAction: () {
                    setState(() => _error = null);
                    _load();
                  },
                ),
      body: _loading
          ? const AppSkeletonList(rows: 5)
          : !_draft.loaded || _draft.readFailed
              ? AppEmptyState(
                  title: l10n.noRequestYet,
                  message: l10n.startWithPhotoSummary,
                  actionLabel: l10n.startWithPhotos,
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
                                  l10n.summaryReadyCount(f.digits(ready.done), f.digits(ready.total)),
                                  style: AppText.of(context).sectionTitle,
                                ),
                              ),
                              AppPill(label: _sectionOf(l10n)),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            ready.done == ready.total ? l10n.everythingIsReady : l10n.canStillSendIt,
                            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    if (_rooms.isNotEmpty) ...[
                      AppSectionLabel(l10n.roomSectionLabel),
                      const SizedBox(height: AppSpace.x2),
                      AppSummaryRow(
                        title: _roomName(l10n, 0),
                        detail: roomDetailSummary(l10n, _rooms.first),
                        // تعديل الأوضة بيفتح أول خطوة فيها (الصور والمكان).
                        onEdit: () => _edit('room/0/camera'),
                      ),
                      const AppDivider(),
                      AppSectionLabel(l10n.sizesSectionLabel),
                      const SizedBox(height: AppSpace.x2),
                      AppSummaryRow(
                        title: _roomName(l10n, 0),
                        detail: measurementsSummary(l10n, _rooms.first),
                        onEdit: () => _edit('room/0/size'),
                      ),
                      const AppDivider(),
                      AppSectionLabel(l10n.answersSectionLabel),
                      const SizedBox(height: AppSpace.x2),
                      AppSummaryRow(
                        // اسم الأوضة زي باقي الأقسام: عنوان القسم فوقه
                        // مكتوب «الإجابات» خلاص، فالصف ميكررش نفس الكلمة.
                        title: _roomName(l10n, 0),
                        detail: answersSummary(l10n, _rooms.first),
                        onEdit: () => _edit('room/0/finish'),
                      ),
                      const SizedBox(height: AppSpace.x4),
                    ],
                    AppSectionLabel(l10n.photos),
                    const SizedBox(height: AppSpace.x2),
                    AppThumbStrip(
                      children: [
                        for (var i = 0; i < _photos.length; i++)
                          AppThumb(number: i + 1, imageUrl: _urls[_photos[i].id]),
                        AppAddThumb(
                          onTap: () => _edit('room/${photoRoomIndex(_rooms, _photos)}/camera'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppSummaryRow(
                      title: l10n.budget,
                      detail: budgetSummary(l10n, _draft.project),
                      onEdit: () => _edit('budget'),
                    ),
                    const AppDivider(),
                    AppSummaryRow(
                      title: l10n.notes,
                      detail: _notesDetail(l10n),
                      // الملاحظات وميعاد الشغل بيتكتبوا في نفس الخطوة.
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
                      final shown = profileArea;
                      if (shown.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.summaryWillBeSentTo(shown),
                            style: AppText.of(context)
                                .caption.copyWith(color: AppColors.muted)
                                .copyWith(color: AppColors.ink2),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () async {
                                context.push('/account/details');
                                if (context.mounted) _load();
                              },
                              child: Text(l10n.change),
                            ),
                          ),
                          const SizedBox(height: AppSpace.x2),
                        ],
                      );
                    }),
                    OmranBanner(
                      message: l10n.thereSNoPrice,
                      tone: OmranBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: l10n.sendRequest,
        onPressed: _photos.isEmpty || _submitting || _offline ? null : _submit,
      ),
      secondary: AppButtonSecondary(
        label: l10n.backToEdit,
        onPressed: () => context.pop(),
      ),
    );
  }
}
