// صفحة مرحلة واحدة في التنفيذ: العميل بيدخلها من كارت المرحلة، بيلاقي صور
// الورشة وملاحظاتها وتواريخها، وشايف هو فين في المسار.
//
// الصفحة مصممة كرحلة: هيدر بيقول هو فين، جاليري بمساحة للصور، ملاحظة
// الورشة، وبعدها المسار كامل — مش جدول بيانات.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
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
          final stage = stages[index];
          final urls =
              ref
                  .watch(stagePhotoUrlsProvider((requestId, stageKey)))
                  .valueOrNull ??
              const <String>[];
          return _Body(
            stage: stage,
            stages: stages,
            index: index,
            urls: urls,
            imageFor: ref.watch(stageImageBuilderProvider),
            orderNumber: (data['order_number'] as String? ?? '').trim(),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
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
    final text = AppText.of(context);
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        // هيدر المرحلة: هو فين في الرحلة، وحالتها، وتاريخها.
        Container(
          margin: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s12,
            AppSpace.screenPadding,
            0,
          ),
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.onDarkSoft.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(stages.length)}',
                      style: text.caption.copyWith(color: AppColors.onDarkSoft),
                    ),
                  ),
                  const Spacer(),
                  if (orderNumber.isNotEmpty)
                    Text(
                      orderNumber,
                      style: text.caption.copyWith(color: AppColors.onDarkSoft),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              Text(
                stage.title,
                style: text.pageTitle.copyWith(color: AppColors.onDarkSoft),
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                happened.isEmpty
                    ? stage.stateAr
                    : '${stage.stateAr} · $happened',
                style: text.caption.copyWith(
                  color: AppColors.onDarkSoft.withValues(alpha: 0.85),
                ),
              ),
              if (expected.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s2),
                Text(
                  'المتوقع $expected',
                  style: text.caption.copyWith(
                    color: AppColors.onDarkSoft.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s14),
        // الجاليري: مساحة للصور، عدّاد، ونقط بتقول فيه كام صورة.
        if (urls.isNotEmpty)
          _Gallery(urls: urls, imageFor: imageFor)
        else
          _NoPhotos(state: stage.state),
        // ملاحظة الورشة: نص مقروء، مش سطر مضغوط.
        if (stage.note != null && stage.note!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          _Card(
            title: 'ملاحظة الورشة',
            child: Text(
              stage.note!,
              style: text.body.copyWith(color: AppColors.body, height: 1.7),
            ),
          ),
        ],
        if (stage.delayReason != null && stage.delayReason!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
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
                    'سبب التأخير: ${stage.delayReason!}',
                    style: text.caption.copyWith(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
        ],
        // المسار: العميل بيشوف المراحل التلاتة في سطر واحد ويعرف هو فين.
        const SizedBox(height: AppSpace.s14),
        _Card(
          title: 'مسار التنفيذ',
          child: Column(
            children: [
              for (var i = 0; i < stages.length; i++)
                _PathRow(
                  stage: stages[i],
                  first: i == 0,
                  last: i == stages.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// جاليري بمساحة: صورة كبيرة، سحب بينها، عدّاد، ونقط.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.urls, required this.imageFor});
  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final count = widget.urls.length;
    return Column(
      children: [
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _pages,
            itemCount: count,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () =>
                  openPhotoViewer(context, urls: widget.urls, initial: i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.screenPadding,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: widget.imageFor(widget.urls[i]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.primary : AppColors.stepTrack,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            const SizedBox(width: AppSpace.s8),
            Text(
              '${formatCountAr(_index + 1)} / ${formatCountAr(count)}',
              style: text.caption.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

/// مفيش صور لسه: مكان مصمم يقول للعميل إن الصور هتظهر هنا.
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
                ? 'أول ما تبدأ، صور الشغل وهنظهرها هنا.'
                : 'كل صورة الورشة بترفعها بتظهر هنا أول ما تنزل.',
            textAlign: TextAlign.center,
            style: text.caption.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// كارت أبيض بعنوان صغير ومحتوى.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.screenPadding),
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpace.s8),
          child,
        ],
      ),
    );
  }
}

/// سطر في مسار التنفيذ: دايرة وحالتها، والخط الواصل بينها وبين اللي بعدها.
class _PathRow extends StatelessWidget {
  const _PathRow({
    required this.stage,
    required this.first,
    required this.last,
  });

  final ProductionStage stage;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final done = stage.state == StageState.done;
    final current = stage.state == StageState.current;
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final label = happened.isNotEmpty
        ? (done ? 'خلصت $happened' : 'بدأت $happened')
        : switch (stage.state) {
            StageState.next =>
              expected.isEmpty ? 'لسه ما بدأتش' : 'المتوقع $expected',
            StageState.skipped => 'اتخطّت',
            _ => stage.stateAr,
          };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: done || current
                      ? AppColors.primary
                      : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done || current
                        ? AppColors.primary
                        : AppColors.stepTrack,
                    width: 1.5,
                  ),
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 12,
                        color: AppColors.onPrimary,
                      )
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    color: done ? AppColors.primary : AppColors.stepTrack,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.s14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.title,
                    style: text.body.copyWith(
                      color: current ? AppColors.heading : AppColors.body,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
