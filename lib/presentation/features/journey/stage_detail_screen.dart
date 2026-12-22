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
import '../../../widgets/surface_card.dart';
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
      backgroundColor: AppColors.canvas,
      // نفس هيدر صفحة «التنفيذ والتسليم»: عنوان الصفحة الأب، والرجوع من نفس المكان.
      appBar: const JourneyAppBar(
        title: 'التنفيذ والتسليم',
        background: AppColors.canvas,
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

const double _cardRadius = 24;

TextStyle _label(BuildContext context) =>
    AppText.of(context).label.copyWith(color: AppColors.faint);

/// كارت الصفحة: نفس كارت «التنفيذ والتسليم» — أبيض على أرضية كريمية.
Widget _card(BuildContext context, Widget child) =>
    SurfaceCard(child: child);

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
    const bottomSpace = 96.0;
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final statusLine = [
      stage.stateAr,
      if (happened.isNotEmpty) 'بدأت $happened',
    ].join(' · ');

    final blocks = <Widget>[
      _IdentityCard(
        stage: stage,
        index: index,
        count: stages.length,
        orderNumber: orderNumber,
        statusLine: statusLine,
      ),
      const SizedBox(height: AppSpace.s10),
      // شريط المراحل جوه كارت زي باقي الصفحة، وبحشو أوسع عشان مايبانش شريط
      // سايب على الخلفية.
      _card(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CardHead(title: 'المراحل'),
            const SizedBox(height: AppSpace.s10),
            _Stepper(stages: stages),
          ],
        ),
      ),
      if ((stage.note ?? '').trim().isNotEmpty ||
          happened.isNotEmpty ||
          expected.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s10),
        _card(
          context,
          _NoteAndDates(
            note: (stage.note ?? '').trim(),
            happened: happened,
            expected: expected,
            delayReason: stage.delayReason,
          ),
        ),
      ],
    ];

    if (tablet) {
      // تابلت: الصور بتملا العمود اليمين، والمعلومات بعرض ثابت على الشمال.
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
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      // ارتفاع الجاليري محدود: تكبيره لآخر الشاشة بيكبّر
                      // الصورة أكتر من دقتها، فبتطلع مشوشة.
                      builder: (context, box) => Center(
                        child: SizedBox(
                          height: (box.maxHeight * 0.78).clamp(320.0, 560.0),
                          child: urls.isEmpty
                              ? _NoPhotos(state: stage.state)
                              : _Gallery(urls: urls, imageFor: imageFor),
                        ),
                      ),
                    ),
                  ),
                  if (urls.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s10),
                    _Thumbs(urls: urls, imageFor: imageFor),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s18),
            SizedBox(
              width: 340,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: blocks,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        bottomSpace,
      ),
      children: [
        if (urls.isNotEmpty)
          _Hero(urls: urls, imageFor: imageFor)
        else
          _NoPhotos(state: stage.state),
        const SizedBox(height: AppSpace.s12),
        ...blocks,
        if (urls.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Row(
            children: [
              Text(
                'صور المرحلة',
                style: AppText.of(
                  context,
                ).sectionTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: AppSpace.s8),
              Text(
                formatCountAr(urls.length),
                style: _label(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          _Thumbs(urls: urls, imageFor: imageFor),
        ],
        const SizedBox(height: AppSpace.s12),
        Text(
          'الصور والملاحظات بتتحدّث أول ما الورشة تنزّلها',
          style: AppText.of(
            context,
          ).label.copyWith(color: AppColors.faint, height: 1.6),
        ),
      ],
    );
  }
}

/// كارت المرحلة: مكانها في الرحلة، رقم الطلب، اسمها، وحالتها.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.stage,
    required this.index,
    required this.count,
    required this.orderNumber,
    required this.statusLine,
  });

  final ProductionStage stage;
  final int index;
  final int count;
  final String orderNumber;
  final String statusLine;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(count)}',
                  style: text.label.copyWith(color: AppColors.faint),
                ),
              ),
              if (orderNumber.isNotEmpty)
                Text(
                  orderNumber,
                  style: text.label.copyWith(color: AppColors.faint),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            stage.title,
            style: text.displaySmall.copyWith(color: AppColors.heading),
          ),
          if (statusLine.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              statusLine,
              style: text.label.copyWith(
                color: AppColors.primary,
                height: 1.7,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// الهيرو: صورة المرحلة بملء العرض، والعدّاد بس فوقها.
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(_cardRadius),
      child: SizedBox(
        height: 190,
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
                    ).label.copyWith(color: AppColors.onDarkSoft),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// شريط المراحل: نقط صغيرة وخط رفيع، والحالية هي الوحيدة العريضة.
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
                padding: const EdgeInsets.only(bottom: 26),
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
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: done ? AppColors.primary : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: now || done ? AppColors.primary : AppColors.stepTrack,
              width: now ? 3 : 1,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          stage.title,
          style: text.label.copyWith(
            color: now ? AppColors.heading : AppColors.faint,
            fontWeight: now ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// ملاحظة الورشة والتواريخ في كارت واحد.
class _NoteAndDates extends StatelessWidget {
  const _NoteAndDates({
    required this.note,
    required this.happened,
    required this.expected,
    this.delayReason,
  });

  final String note;
  final String happened;
  final String expected;
  final String? delayReason;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note.isNotEmpty) ...[
          Text('ملاحظة الورشة', style: _label(context)),
          const SizedBox(height: AppSpace.s8),
          Text(
            note,
            style: text.bodyLarge.copyWith(
              color: AppColors.body,
              height: 1.8,
            ),
          ),
        ],
        if (delayReason != null && delayReason!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpace.s10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: AppIconSize.md,
                color: AppColors.danger,
              ),
              const SizedBox(width: AppSpace.s6),
              Expanded(
                child: Text(
                  'سبب التأخير: ${delayReason!.trim()}',
                  style: text.label.copyWith(
                    color: AppColors.danger,
                    height: 1.7,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (note.isNotEmpty) const SizedBox(height: AppSpace.s14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Fact(label: 'بدأت', value: happened, alignStart: true),
            ),
            Expanded(
              child: _Fact(label: 'المتوقع', value: expected, alignStart: false),
            ),
          ],
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    required this.alignStart,
  });

  final String label;
  final String value;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: alignStart
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(label, style: _label(context)),
        const SizedBox(height: AppSpace.s3),
        Text(
          value.isEmpty ? '—' : value,
          textAlign: alignStart ? TextAlign.start : TextAlign.end,
          style: text.bodyLarge.copyWith(color: AppColors.heading),
        ),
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
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s8),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => openPhotoViewer(
            context,
            urls: urls,
            initial: i,
            imageBuilder: imageFor,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            child: SizedBox(width: 64, height: 64, child: imageFor(urls[i])),
          ),
        ),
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
    return _card(
      context,
      Column(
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
            style: text.bodyLarge.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            waiting
                ? 'أول ما تبدأ، صور الشغل هتظهر هنا.'
                : 'كل صورة الورشة بترفعها بتظهر هنا أول ما تنزل.',
            style: text.label.copyWith(color: AppColors.faint, height: 1.7),
          ),
        ],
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
      borderRadius: BorderRadius.circular(_cardRadius),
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
        decoration: const BoxDecoration(color: AppColors.canvas),
        child: SizedBox(
          height: 50,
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
              color: AppColors.onPrimary,
            ),
            label: Text(
              'افتح محادثة الفني',
              style: AppText.of(
                context,
              ).button.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
