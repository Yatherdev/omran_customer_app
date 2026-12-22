// صفحة مرحلة واحدة في التنفيذ — نفس لغة صفحة «التنفيذ والتسليم».
//
// الصورة بملء العرض من غير أي نص أبيض فوقها، وتحتها اسم المرحلة وحالتها،
// شريط المراحل، ملاحظة الورشة، التواريخ، ثم صور المرحلة والمراحل الجاية.
// كل الفواصل خطوط رفيعة، والكروت والظلال اتشالت. زرار المحادثة ثابت تحت.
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
import 'journey_shared.dart';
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
      // نفس هيدر صفحة «التنفيذ والتسليم»: عنوان الصفحة الأب، والرجوع من نفس المكان.
      appBar: const JourneyAppBar(title: 'التنفيذ والتسليم'),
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

TextStyle _label(BuildContext context) =>
    AppText.of(context).caption.copyWith(color: AppColors.faint);

TextStyle _display(BuildContext context) =>
    AppText.of(context).display.copyWith(color: AppColors.heading);

Widget _rule() => Container(height: 1, color: AppColors.dividerSoft);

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
    final next = _upcoming(stages);

    final head = <Widget>[
      _StageHeading(
        stage: stage,
        index: index,
        count: stages.length,
        orderNumber: orderNumber,
      ),
      const SizedBox(height: AppSpace.s20),
      _rule(),
      const SizedBox(height: AppSpace.s16),
      _Stepper(stages: stages),
      const SizedBox(height: AppSpace.s16),
      _rule(),
      if (stage.note != null && stage.note!.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s18),
        _NoteSection(note: stage.note!),
      ],
      if (stage.delayReason != null && stage.delayReason!.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s14),
        _DelayLine(reason: stage.delayReason!),
      ],
      const SizedBox(height: AppSpace.s18),
      _Facts(stage: stage),
    ];

    final tail = <Widget>[
      if (next.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s20),
        _NextStages(stages: next),
      ],
    ];

    if (tablet) {
      // تابلت: الصور بتملا العمود الشمال، والمعلومات بتملا اليمين.
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.s14,
          AppSpace.screenPadding,
          bottomSpace,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  Expanded(
                    child: urls.isEmpty
                        ? _NoPhotos(state: stage.state)
                        : _Gallery(urls: urls, imageFor: imageFor),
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
              child: LayoutBuilder(
                // لو المحتوى أقصر من الشاشة بيتوسّط رأسيًا، فمفيش فراغ ميت
                // تحت العمود، ولو أطول بيسكرول عادي.
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [...head, ...tail],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: bottomSpace),
      children: [
        if (urls.isNotEmpty)
          _Hero(urls: urls, imageFor: imageFor)
        else
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            child: _NoPhotos(state: stage.state),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [const SizedBox(height: AppSpace.s20), ...head],
          ),
        ),
        if (urls.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
            ),
            child: Row(
              children: [
                Text('صور المرحلة', style: _label(context)),
                const SizedBox(width: AppSpace.s8),
                Text(
                  formatCountAr(urls.length),
                  style: _label(context).copyWith(color: AppColors.quieterText),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          _Thumbs(urls: urls, imageFor: imageFor),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [...tail, const SizedBox(height: AppSpace.s16), const _UpdateHint()],
          ),
        ),
      ],
    );
  }
}

/// الهيرو: صورة المرحلة بملء العرض، والعدّاد بس فوقها.
///
/// مفيش أي نص أبيض على الصورة، فمفيش سطر بيتوه على جدار فاتح أو باب غامق،
/// ورقم الطلب مش بيطفو في النص — مكانه بقى فوق مع اسم المرحلة.
class _Hero extends StatefulWidget {
  const _Hero({required this.urls, required this.imageFor});

  final List<String> urls;
  final StageImageBuilder imageFor;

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
    return SizedBox(
      height: 300,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => openPhotoViewer(
                context,
                urls: widget.urls,
                initial: i,
                imageBuilder: widget.imageFor,
              ),
              child: widget.imageFor(widget.urls[i]),
            ),
          ),
          if (widget.urls.length > 1)
            PositionedDirectional(
              top: AppSpace.s12,
              end: AppSpace.s12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  // غامق كفاية إنه يتقرا فوق جدار أبيض وفوق خشب غامق.
                  color: AppColors.heading.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  // «١ من ٤» مش «١ / ٤»: الشرطة المايلة بتقلب الترتيب في RTL.
                  '${formatCountAr(_index + 1)} من '
                  '${formatCountAr(widget.urls.length)}',
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.onDarkSoft),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// اسم المرحلة: مكانها في الرحلة، رقم الطلب، الاسم، وحالتها.
class _StageHeading extends StatelessWidget {
  const _StageHeading({
    required this.stage,
    required this.index,
    required this.count,
    required this.orderNumber,
  });

  final ProductionStage stage;
  final int index;
  final int count;
  final String orderNumber;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final current = stage.state == StageState.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(count)}',
              style: _label(context),
            ),
            const Spacer(),
            if (orderNumber.isNotEmpty)
              Text(orderNumber, style: _label(context)),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Text(stage.title, style: _display(context)),
        const SizedBox(height: AppSpace.s6),
        Text(
          stage.stateAr,
          style: text.caption.copyWith(
            color: current ? AppColors.primary : AppColors.muted,
          ),
        ),
      ],
    );
  }
}

/// شريط المراحل: خط رفيع، نقط صغيرة، والمرحلة الحالية هي الوحيدة العريضة.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.stages});
  final List<ProductionStage> stages;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Container(
                  height: 1,
                  color: stages[i - 1].state == StageState.done
                      ? AppColors.primary
                      : AppColors.hairline,
                ),
              ),
            ),
          _Station(stage: stages[i]),
        ],
      ],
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
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: done ? AppColors.primary : AppColors.page,
            shape: BoxShape.circle,
            border: Border.all(
              color: now || done ? AppColors.primary : AppColors.stepTrack,
              width: now ? 2.5 : 1,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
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

/// ملاحظة الورشة: ليبل صغير ونص مقروء بمساحة سطور مريحة — من غير كارت.
class _NoteSection extends StatelessWidget {
  const _NoteSection({required this.note});
  final String note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ملاحظة الورشة', style: _label(context)),
        const SizedBox(height: AppSpace.s8),
        Text(
          note,
          style: text.body.copyWith(color: AppColors.body, height: 1.9),
        ),
      ],
    );
  }
}

class _DelayLine extends StatelessWidget {
  const _DelayLine({required this.reason});
  final String reason;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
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
            style: text.caption.copyWith(color: AppColors.danger, height: 1.7),
          ),
        ),
      ],
    );
  }
}

/// التواريخ كخلية عرض: ليبل صغير فوق القيمة، والعمودين على نفس السطر.
class _Facts extends StatelessWidget {
  const _Facts({required this.stage});
  final ProductionStage stage;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    if (happened.isEmpty && expected.isEmpty) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('بدأت', style: _label(context)),
              const SizedBox(height: AppSpace.s4),
              Text(
                happened.isEmpty ? '—' : happened,
                style: text.body.copyWith(color: AppColors.heading),
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('المتوقع', style: _label(context)),
              const SizedBox(height: AppSpace.s4),
              Text(
                expected.isEmpty ? '—' : expected,
                style: text.body.copyWith(color: AppColors.heading),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// المراحل الجاية بتواريخها — سطور بخطوط رفيعة، مش كارت.
class _NextStages extends StatelessWidget {
  const _NextStages({required this.stages});
  final List<ProductionStage> stages;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('المراحل الجاية', style: _label(context)),
        const SizedBox(height: AppSpace.s2),
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0) _rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    stages[i].title,
                    style: text.body.copyWith(color: AppColors.heading),
                  ),
                ),
                Text(
                  formatDateAr(stages[i].expectedOn).isEmpty
                      ? 'لسه ما بدأتش'
                      : 'المتوقع ${formatDateAr(stages[i].expectedOn)}',
                  style: text.caption.copyWith(color: AppColors.faint),
                ),
              ],
            ),
          ),
        ],
      ],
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
    return Text(
      'الصور والملاحظات بتتحدّث أول ما الورشة تنزّلها',
      style: AppText.of(context).caption.copyWith(
        color: AppColors.faint,
        height: 1.6,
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
    final waiting = state == StageState.next;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.photo_camera_back_outlined,
            size: AppIconSize.lg,
            color: AppColors.faint,
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            waiting
                ? 'المرحلة دي لسه ما بدأتش'
                : 'الورشة لسه ما رفعتش صور للمرحلة دي',
            style: text.body.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            waiting
                ? 'أول ما تبدأ، صور الشغل هتظهر هنا.'
                : 'كل صورة الورشة بترفعها بتظهر هنا أول ما تنزل.',
            style: text.caption.copyWith(color: AppColors.muted, height: 1.7),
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
      final id = await ref.read(chatRepositoryProvider).openRequestChat(
        requestId,
      );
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
          AppSpace.s10,
          AppSpace.screenPadding,
          AppSpace.s10,
        ),
        decoration: const BoxDecoration(
          color: AppColors.page,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: () => _openChat(context, ref),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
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
  const _Gallery({required this.urls, required this.imageFor});

  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.row),
      child: PageView.builder(
        itemCount: urls.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => openPhotoViewer(
            context,
            urls: urls,
            initial: i,
            imageBuilder: imageFor,
          ),
          child: imageFor(urls[i]),
        ),
      ),
    );
  }
}

List<ProductionStage> _upcoming(List<ProductionStage> stages) => [
  for (final s in stages)
    if (s.state == StageState.next) s,
];
