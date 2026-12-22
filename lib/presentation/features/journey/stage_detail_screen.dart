// صفحة مرحلة واحدة في التنفيذ — اتجاه «الألبوم».
//
// الصورة أول حاجة: هيرو بملء العرض والاسم فوقه، تحته شريط المراحل، وملاحظة
// الورشة، والتواريخ، ومصغّرات الصور. زرار المحادثة ثابت تحت ومش بيغطي حاجة.
// على التابلت الشاشة بتتقسم عمودين: الصور على ناحية والمعلومات على التانية.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/omran_back_button.dart';
import 'production_data.dart';

class StageDetailScreen extends ConsumerWidget {
  const StageDetailScreen({
    super.key,
    required this.requestId,
    required this.stageKey,
  });

  final String requestId;
  final String stageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderStagesProvider(requestId));
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: AppSpace.s12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: Text(stageTitlesAr[stageKey] ?? 'المرحلة'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل المرحلة',
          onRetry: () => ref.invalidate(orderStagesProvider(requestId)),
        ),
        data: (data) {
          final stages = buildStages(data);
          final index = stages.indexWhere((s) => s.key == stageKey);
          if (index < 0) {
            return const AppEmptyState(
              title: 'المرحلة مش موجودة',
              message: 'المرحلة دي مش جزء من الطلب.',
            );
          }
          final urls =
              ref
                  .watch(stagePhotoUrlsProvider((requestId, stageKey)))
                  .valueOrNull ??
              const <String>[];
          return _AlbumPage(
            stage: stages[index],
            stages: stages,
            index: index,
            urls: urls,
            imageFor: ref.watch(stageImageBuilderProvider),
            orderNumber: (data['order_number'] as String? ?? '').trim(),
          );
        },
      ),
      bottomNavigationBar: _ChatBar(requestId: requestId),
    );
  }
}

class _AlbumPage extends StatelessWidget {
  const _AlbumPage({
    required this.stage,
    required this.stages,
    required this.index,
    required this.urls,
    required this.imageFor,
    required this.orderNumber,
  });

  final ProductionStage stage;
  final List<ProductionStage> stages;
  final int index;
  final List<String> urls;
  final StageImageBuilder imageFor;
  final String orderNumber;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final tablet = width >= 640;
    // مساحة تحت عشان الزرار الثابت ما يغطي آخر حاجة في الصفحة.
    const bottomSpace = AppSpace.s24;

    if (tablet) {
      // تابلت: الجاليري بيملا العمود الشمال لآخر الشاشة، والكروت بتملا اليمين.
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.s14,
          AppSpace.screenPadding,
          bottomSpace,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            const thumbsHeight = 150.0;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      Expanded(
                        child: urls.isEmpty
                            ? _NoPhotos(state: stage.state)
                            : _Gallery(
                                urls: urls,
                                imageFor: imageFor,
                                height: (box.maxHeight - thumbsHeight).clamp(
                                  240.0,
                                  2000.0,
                                ),
                              ),
                      ),
                      if (urls.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s10),
                        _Thumbs(urls: urls, imageFor: imageFor),
                      ],
                      const SizedBox(height: AppSpace.s10),
                      const _UpdateHint(),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s18),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, inner) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: inner.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _TitleBlock(
                                    stage: stage,
                                    index: index,
                                    count: stages.length,
                                    orderNumber: orderNumber,
                                    onDark: false,
                                  ),
                                  _JourneyStrip(stages: stages),
                                  if (stage.note != null &&
                                      stage.note!.isNotEmpty) ...[
                                    _NoteCard(note: stage.note!),
                                  ],
                                  if (stage.delayReason != null &&
                                      stage.delayReason!.isNotEmpty) ...[
                                    _DelayCard(reason: stage.delayReason!),
                                  ],
                                  _DatesCard(stage: stage),
                                  if (_upcoming(stages).isNotEmpty) ...[
                                    _UpcomingCard(stages: _upcoming(stages)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: bottomSpace),
      children: [
        // الهيرو: الصورة بملء العرض والاسم فوقها.
        if (urls.isNotEmpty)
          _Hero(
            urls: urls,
            imageFor: imageFor,
            stage: stage,
            index: index,
            count: stages.length,
            orderNumber: orderNumber,
          )
        else
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              0,
            ),
            child: _TitleBlock(
              stage: stage,
              index: index,
              count: stages.length,
              orderNumber: orderNumber,
              onDark: true,
            ),
          ),
        if (urls.isEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          _NoPhotos(state: stage.state),
        ],
        const SizedBox(height: AppSpace.s14),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screenPadding,
          ),
          child: _JourneyStrip(stages: stages),
        ),
        if (stage.note != null && stage.note!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            child: _NoteCard(note: stage.note!),
          ),
        ],
        if (stage.delayReason != null && stage.delayReason!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            child: _DelayCard(reason: stage.delayReason!),
          ),
        ],
        const SizedBox(height: AppSpace.s12),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screenPadding,
          ),
          child: _DatesCard(stage: stage),
        ),
        if (urls.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpace.screenPadding,
            ),
            child: Text(
              'صور المرحلة',
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.muted),
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          _Thumbs(urls: urls, imageFor: imageFor),
        ],
        if (_upcoming(stages).isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            child: _UpcomingCard(stages: _upcoming(stages)),
          ),
        ],
      ],
    );
  }
}

/// الهيرو: جاليري بيسحب، عدّاد حقيقي بعدد الصور، والاسم فوق الصورة.
class _Hero extends StatefulWidget {
  const _Hero({
    required this.urls,
    required this.imageFor,
    required this.stage,
    required this.index,
    required this.count,
    required this.orderNumber,
  });

  final List<String> urls;
  final StageImageBuilder imageFor;
  final ProductionStage stage;
  final int index;
  final int count;
  final String orderNumber;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return SizedBox(
      height: 240,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () =>
                  openPhotoViewer(context, urls: widget.urls, initial: i),
              child: widget.imageFor(widget.urls[i]),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: <Color>[
                    AppColors.heading.withValues(alpha: 0.86),
                    AppColors.heading.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                  stops: const <double>[0, 0.45, 1],
                ),
              ),
            ),
          ),
          // العدّاد: نفس عدد الصور اللي في الجاليري بالظبط.
          PositionedDirectional(
            top: AppSpace.s12,
            end: AppSpace.s12,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s10,
                vertical: AppSpace.s4,
              ),
              decoration: BoxDecoration(
                color: AppColors.heading.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                '${formatCountAr(_index + 1)} / ${formatCountAr(widget.urls.length)}',
                style: text.caption.copyWith(color: AppColors.onDarkSoft),
              ),
            ),
          ),
          PositionedDirectional(
            start: AppSpace.screenPadding,
            end: AppSpace.screenPadding,
            bottom: AppSpace.s16,
            child: _TitleBlock(
              stage: widget.stage,
              index: widget.index,
              count: widget.count,
              orderNumber: widget.orderNumber,
              onDark: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// اسم المرحلة ومكانها وحالتها وتواريخها.
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.stage,
    required this.index,
    required this.count,
    required this.orderNumber,
    required this.onDark,
  });

  final ProductionStage stage;
  final int index;
  final int count;
  final String orderNumber;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // الكارت نفسه غامق في الحالتين (فوق الصورة أو ككارت)، فالنص دايمًا فاتح.
    const fg = AppColors.onDarkSoft;
    final soft = AppColors.onDarkSoft.withValues(alpha: 0.85);
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(count)}',
              style: text.caption.copyWith(color: soft),
            ),
            const Spacer(),
            if (orderNumber.isNotEmpty)
              Text(orderNumber, style: text.caption.copyWith(color: soft)),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Text(stage.title, style: text.pageTitle.copyWith(color: fg)),
        const SizedBox(height: AppSpace.s6),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s8,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.onDarkSoft.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                stage.stateAr,
                style: text.caption.copyWith(color: AppColors.onDarkSoft),
              ),
            ),
            if (happened.isNotEmpty)
              Text('بدأت $happened', style: text.caption.copyWith(color: soft)),
            if (expected.isNotEmpty)
              Text(
                '· المتوقع $expected',
                style: text.caption.copyWith(color: soft),
              ),
          ],
        ),
      ],
    );

    if (onDark) return content;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: content,
    );
  }
}

List<ProductionStage> _upcoming(List<ProductionStage> stages) => [
  for (final s in stages)
    if (s.state == StageState.next) s,
];

/// المراحل الجاية بتواريخها — بتكمّل العمود على التابلت.
class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.stages});
  final List<ProductionStage> stages;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('بعد كده', style: text.caption.copyWith(color: AppColors.muted)),
          const SizedBox(height: AppSpace.s8),
          for (final s in stages)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.title,
                      style: text.body.copyWith(color: AppColors.body),
                    ),
                  ),
                  Text(
                    formatDateAr(s.expectedOn).isEmpty
                        ? 'لسه ما بدأتش'
                        : 'المتوقع ${formatDateAr(s.expectedOn)}',
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// شريط المراحل التلاتة: العميل بيعرف هو فين في الرحلة.
class _JourneyStrip extends StatelessWidget {
  const _JourneyStrip({required this.stages});
  final List<ProductionStage> stages;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Row(
        children: [
          for (var i = 0; i < stages.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: AppSpace.s16),
                  color:
                      stages[i].state == StageState.done ||
                          stages[i].state == StageState.current
                      ? AppColors.primary
                      : AppColors.stepTrack,
                ),
              ),
            _Station(stage: stages[i]),
          ],
        ],
      ),
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({required this.stage});
  final ProductionStage stage;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final now = stage.state == StageState.current;
    final done = stage.state == StageState.done;
    return Column(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: now || done ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: now || done ? AppColors.primary : AppColors.stepTrack,
              width: 2,
            ),
          ),
          child: done
              ? const Icon(
                  Icons.check_rounded,
                  size: 11,
                  color: AppColors.onPrimary,
                )
              : now
              ? const Icon(Icons.circle, size: 6, color: AppColors.onPrimary)
              : null,
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          stage.title,
          style: text.caption.copyWith(
            color: now ? AppColors.heading : AppColors.muted,
            fontWeight: now ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// ملاحظة الورشة: نص مقروء بمساحة سطور مريحة.
class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note});
  final String note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.format_quote_rounded,
                size: AppIconSize.lg,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpace.s6),
              Text(
                'ملاحظة الورشة',
                style: text.caption.copyWith(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            note,
            style: text.body.copyWith(color: AppColors.body, height: 1.8),
          ),
        ],
      ),
    );
  }
}

class _DelayCard extends StatelessWidget {
  const _DelayCard({required this.reason});
  final String reason;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.schedule_outlined,
            size: AppIconSize.md,
            color: AppColors.danger,
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(
              'سبب التأخير: $reason',
              style: text.caption.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _DatesCard extends StatelessWidget {
  const _DatesCard({required this.stage});
  final ProductionStage stage;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    if (happened.isEmpty && expected.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s14,
        vertical: AppSpace.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'بدأت',
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  happened.isEmpty ? '—' : happened,
                  style: text.body.copyWith(color: AppColors.heading),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.hairline),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'المتوقع',
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  expected.isEmpty ? '—' : expected,
                  style: text.body.copyWith(color: AppColors.heading),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// مصغّرات الصور: الضغط بيفتح الصورة نفسها في العارض.
class _Thumbs extends StatelessWidget {
  const _Thumbs({required this.urls, required this.imageFor});
  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenPadding),
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s6),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => openPhotoViewer(
            context,
            urls: urls,
            initial: i,
            imageBuilder: imageFor,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.row),
            child: SizedBox(width: 64, height: 64, child: imageFor(urls[i])),
          ),
        ),
      ),
    );
  }
}

class _UpdateHint extends StatelessWidget {
  const _UpdateHint();

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s12),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border2),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.update,
            size: AppIconSize.md,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(
              'الصور والملاحظات بتتحدّث أول ما الورشة تنزّلها',
              style: text.caption.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// مفيش صور للمرحلة: حالة مصممة، مش فراغ.
class _NoPhotos extends StatelessWidget {
  const _NoPhotos({required this.state});
  final StageState state;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.screenPadding),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s24,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            child: const Icon(
              Icons.photo_camera_back_outlined,
              color: AppColors.primary,
              size: AppIconSize.lg,
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            state == StageState.next
                ? 'المرحلة دي لسه ما بدأتش'
                : 'الورشة لسه ما رفعتش صور للمرحلة دي',
            textAlign: TextAlign.center,
            style: text.sectionTitle.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            state == StageState.next
                ? 'أول ما تبدأ، صور الشغل هتظهر هنا.'
                : 'كل صورة الورشة بترفعها بتظهر هنا أول ما تنزل.',
            textAlign: TextAlign.center,
            style: text.caption.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// زرار المحادثة الثابت تحت — بره المحتوى، فمش بيغطي حاجة.
class _ChatBar extends ConsumerWidget {
  const _ChatBar({required this.requestId});
  final String requestId;

  /// نفس مسار محادثة الطلب اللي في شاشة التنفيذ.
  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
    try {
      final id = await ref
          .read(chatRepositoryProvider)
          .openRequestChat(requestId);
      if (!context.mounted) return;
      if (id.isNotEmpty) context.push('/chat/$id');
    } catch (e) {
      logError('stage_detail_screen._openChat', e);
      if (!context.mounted) return;
      showOmranToast(
        context,
        failureFrom(e, operation: 'open_request_chat').message,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.s8,
          AppSpace.screenPadding,
          AppSpace.s8,
        ),
        decoration: const BoxDecoration(
          color: AppColors.page,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: () => _openChat(context, ref),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
            ),
            icon: const Icon(
              Icons.chat_bubble_outline,
              size: AppIconSize.md,
              color: AppColors.onDarkSoft,
            ),
            label: Text(
              'افتح محادثة الفني',
              style: AppText.of(
                context,
              ).body.copyWith(color: AppColors.onDarkSoft),
            ),
          ),
        ),
      ),
    );
  }
}

/// جاليري بمساحة: بيتستخدم في التابلت.
class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.urls,
    required this.imageFor,
    required this.height,
  });

  final List<String> urls;
  final StageImageBuilder imageFor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: PageView.builder(
        itemCount: urls.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => openPhotoViewer(
            context,
            urls: urls,
            initial: i,
            imageBuilder: imageFor,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: imageFor(urls[i]),
          ),
        ),
      ),
    );
  }
}
