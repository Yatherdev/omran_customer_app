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
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/feedback.dart';
import '../payment/payment_data.dart';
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
    final orderNumber =
        ref.watch(orderNumberProvider(requestId)).valueOrNull ?? '';
    return Scaffold(
      backgroundColor: AppColors.canvasTop,
      // نفس هيدر صفحة «التنفيذ والتسليم»: العنوان ورقم الطلب تحته.
      appBar: JourneyAppBar(
        title: 'التنفيذ والتسليم',
        subtitle: orderNumber.isEmpty ? null : orderNumber,
        background: AppColors.canvasTop,
      ),
      body: WarmBackdrop(
        child: async.when(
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
      ),
      bottomNavigationBar: _ChatBar(requestId: requestId),
    );
  }
}

const double _cardRadius = 24;

TextStyle _label(BuildContext context) =>
    AppText.of(context).label.copyWith(color: AppColors.faint);

/// كارت الصفحة: نفس كارت «التنفيذ والتسليم» — أبيض على أرضية كريمية.
Widget _card(BuildContext context, Widget child) => SurfaceCard(child: child);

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
      // شريط المراحل جوه كارت زي باقي الصفحة.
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
        const SizedBox(height: AppSpace.s12),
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
                  LayoutBuilder(
                    builder: (context, box) => HeroCard(
                      height: (box.maxHeight * 0.62).clamp(280.0, 460.0),
                      label:
                          'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(stages.length)}',
                      title: stage.title,
                      sub: statusLine,
                      image: urls.isEmpty
                          ? null
                          : _Gallery(urls: urls, imageFor: imageFor),
                      topTrailing: urls.isEmpty
                          ? null
                          : OnImageBadge(
                              text:
                                  '${formatCountAr(1)} من ${formatCountAr(urls.length)}',
                            ),
                    ),
                  ),
                  if (urls.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s12),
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
        AppSpace.s16,
        AppSpace.s12,
        AppSpace.s16,
        bottomSpace,
      ),
      children: [
        HeroCard(
          label:
              'المرحلة ${formatCountAr(index + 1)} من ${formatCountAr(stages.length)}',
          title: stage.title,
          sub: statusLine,
          image: urls.isEmpty ? null : _Gallery(urls: urls, imageFor: imageFor),
          topTrailing: urls.isEmpty
              ? null
              : OnImageBadge(
                  text: '${formatCountAr(1)} من ${formatCountAr(urls.length)}',
                ),
        ),
        const SizedBox(height: AppSpace.s12),
        ...blocks,
        if (urls.isEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _card(
            context,
            Row(
              children: [
                const TintedIcon(
                  icon: Icons.photo_camera_outlined,
                  color: AppColors.amberDeep,
                  tint: AppColors.amberTint,
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text(
                    'الورشة لسه ما رفعتش صور للمرحلة دي',
                    style: AppText.of(
                      context,
                    ).body.copyWith(color: AppColors.heading, height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (urls.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _card(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'صور المرحلة',
                      style: AppText.of(
                        context,
                      ).pageTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    StatusBadge(
                      text: formatCountAr(urls.length),
                      color: AppColors.amberDeep,
                      tint: AppColors.amberTint,
                      dot: false,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s10),
                _Thumbs(urls: urls, imageFor: imageFor),
              ],
            ),
          ),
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

/// شريط المراحل: نقط صغيرة وخط رفيع، والحالية هي الوحيدة العريضة.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.stages});
  final List<ProductionStage> stages;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                // الخط في نص الدايرة بالظبط.
                padding: const EdgeInsets.only(top: 13),
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    color: stages[i - 1].state == StageState.done
                        ? AppColors.primary
                        : AppColors.stepTrack,
                    borderRadius: BorderRadius.circular(2),
                  ),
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
    final date = formatDateAr(done ? stage.happenedOn : stage.expectedOn);
    final (
      Color dot,
      Color ring,
      Color ink,
      IconData icon,
    ) = switch (stage.state) {
      StageState.done => (
        AppColors.primary,
        AppColors.primary,
        AppColors.heading,
        Icons.check_rounded,
      ),
      StageState.current => (
        AppColors.amberTint,
        AppColors.amber,
        AppColors.amberDeep,
        Icons.handyman_outlined,
      ),
      StageState.skipped => (
        AppColors.inputFill,
        AppColors.stepTrack,
        AppColors.faint,
        Icons.remove_rounded,
      ),
      StageState.next => (
        AppColors.inputFill,
        AppColors.stepTrack,
        AppColors.faint,
        Icons.schedule_outlined,
      ),
    };
    return SizedBox(
      width: 84,
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
              border: Border.all(color: ring, width: done ? 0 : 2),
            ),
            child: Icon(icon, size: 15, color: done ? AppColors.white : ink),
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            stage.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: text.label.copyWith(
              color: now || done ? AppColors.heading : AppColors.faint,
              fontWeight: now || done ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
          if (date.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                date,
                maxLines: 1,
                style: text.label.copyWith(
                  color: now ? AppColors.amberDeep : AppColors.faint,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ),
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
          const CardHead(title: 'ملاحظة الورشة'),
          const SizedBox(height: AppSpace.s8),
          Text(
            note,
            style: text.bodyLarge.copyWith(color: AppColors.body, height: 1.8),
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
        if (note.isNotEmpty || delayReason != null) ...[
          const SizedBox(height: AppSpace.s14),
          Container(height: 1, color: AppColors.hairline),
          const SizedBox(height: AppSpace.s12),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Fact(label: 'بدأت', value: happened, alignStart: true),
            ),
            Expanded(
              child: _Fact(
                label: 'المتوقع',
                value: expected,
                alignStart: false,
              ),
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
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s10),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => openPhotoViewer(
            context,
            urls: urls,
            initial: i,
            imageBuilder: imageFor,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            child: SizedBox(width: 96, height: 96, child: imageFor(urls[i])),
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
          AppSpace.s10,
          AppSpace.screenPadding,
          AppSpace.s10,
        ),
        decoration: const BoxDecoration(color: AppColors.canvasBottom),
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
