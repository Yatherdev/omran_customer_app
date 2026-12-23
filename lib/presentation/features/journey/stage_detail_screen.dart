// صفحة مرحلة واحدة في التنفيذ — نفس لغة صفحة «التنفيذ والتسليم».
//
// شريط المراحل، ثم الصورة الكبيرة وهي نفسها المعرض (بتتسحب)، ثم ملاحظة
// الورشة وكارت التواريخ. مفيش جريد صور منفصل ومفيش زرار تحت: الصفحة كلها
// بتملا الشاشة بمسافات واسعة.
// على التابلت الشاشة بتتقسم عمودين: الصور على ناحية والمعلومات على التانية.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/feedback.dart';
import '../payment/payment_data.dart';
import 'journey_shared.dart';
import 'production_data.dart';

// مقاسات صفحة المرحلة في مكان واحد.
const double _kTabletBreakpoint = 640;
const double _kMaxContentWidth = 620;
const double _kBottomSpace = 32;
const double _kDelayLineHeight = 1.7;
const double _kNoteLineHeight = 1.8;

// الشريط: الخط والعُقد.
const double _kStepperNodeSize = AppSize.stepNode;
const double _kStepperNodeSmall = AppIconSize.lg;
const double _kStepperNodeBorder = AppBorder.strong;
const double _kStepperNodeBorderThin = AppBorder.focus;
const double _kStepperLineHeight = AppBorder.strong;
const double _kStepperCheckSize = AppIconSize.xs;

// المعرض.
const double _kGalleryAspectRatio = 3 / 4;
const double _kGalleryRadius = AppRadius.card;
const double _kGalleryEmptyIconSize = AppSize.glassIconSquare;

// فقاعة الملاحظة.
const double _kAvatarSize = AppSpace.s40;
const double _kAvatarIconSize = AppIconSize.lg;
const double _kNoteRadius = AppRadius.card;
const double _kNoteTailRadius = AppSpace.s4;

/// «تفاصيل مرحلة التصنيع» — العنوان بيتبني من اسم المرحلة نفسها.
String _stagePageTitle(Map<String, dynamic>? loaded, String stageKey) {
  final title = loaded == null
      ? null
      : buildStages(loaded).where((s) => s.key == stageKey).firstOrNull?.title;
  return title == null ? 'تفاصيل المرحلة' : 'تفاصيل مرحلة $title';
}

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
    final pageTitle = _stagePageTitle(async.valueOrNull, stageKey);
    return Scaffold(
      backgroundColor: AppColors.canvasTop,
      // نفس هيدر صفحة «التنفيذ والتسليم»: العنوان ورقم الطلب تحته.
      appBar: JourneyAppBar(
        title: pageTitle,
        reference: orderNumber.isEmpty ? null : orderNumber,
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
            );
          },
        ),
      ),
    );
  }
}

/// كارت الصفحة: نفس كارت «التنفيذ والتسليم» — أبيض على أرضية كريمية.
Widget _card(BuildContext context, Widget child) => SurfaceCard(child: child);

class _AlbumPage extends StatelessWidget {
  const _AlbumPage({
    required this.stage,
    required this.stages,
    required this.index,
    required this.urls,
    required this.imageFor,
  });

  final ProductionStage stage;
  final List<ProductionStage> stages;
  final int index;
  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // على التابلت المحتوى بيتوسّط بعرض مقروء.
    final side = width >= _kTabletBreakpoint
        ? (width - _kMaxContentWidth) / 2
        : AppSpace.s16;
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final note = (stage.note ?? '').trim();

    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        side,
        AppSpace.s10,
        side,
        _kBottomSpace,
      ),
      children: [
        _StagePills(stages: stages, index: index),
        const SizedBox(height: AppSpace.s16),
        _StagePhoto(urls: urls, imageFor: imageFor),
        if (note.isNotEmpty)
          _StageNoteSection(stageTitle: stage.title, note: note),
        if (happened.isNotEmpty || expected.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          _DatesCard(happened: happened, expected: expected),
        ],
        if (stage.delayReason != null &&
            stage.delayReason!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          _DelayCard(reason: stage.delayReason!.trim()),
        ],
      ],
    );
  }
}

/// «ملاحظات ورشة …» + فقاعة الملاحظة.
class _StageNoteSection extends StatelessWidget {
  const _StageNoteSection({required this.stageTitle, required this.note});

  final String stageTitle;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s24),
        Text(
          'ملاحظات ورشة $stageTitle',
          style: AppText.of(
            context,
          ).sectionTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.s10),
        _NoteBubble(note: note),
      ],
    );
  }
}

/// كارت سبب التأخير.
class _DelayCard extends StatelessWidget {
  const _DelayCard({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return _card(
      context,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TintedIcon(
            icon: Icons.schedule_outlined,
            color: AppColors.error,
            tint: AppColors.redTint,
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(
              'سبب التأخير: $reason',
              style: AppText.of(context).body.copyWith(
                color: AppColors.error,
                height: _kDelayLineHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط المراحل: خط رفيع على الخلفية مباشرة — من غير أي بليل خلفه.
/// اللي قبل المرحلة الحالية مليان، والمرحلة الحالية أكبر عُقدة وأبرزها.
class _StagePills extends StatelessWidget {
  const _StagePills({required this.stages, required this.index});

  final List<ProductionStage> stages;
  final int index;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final n = stages.length;
    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / n;
        const nodeBox = _kStepperNodeSize;
        const lineTop = nodeBox / 2 - 1;
        final trackStart = cell / 2;
        final trackWidth = cell * (n - 1);
        final filled = cell * index;
        return Stack(
          children: [
            PositionedDirectional(
              start: trackStart,
              width: trackWidth,
              top: lineTop,
              child: Container(
                height: _kStepperLineHeight,
                color: AppColors.stepTrack,
              ),
            ),
            if (filled > 0)
              PositionedDirectional(
                start: trackStart,
                width: filled,
                top: lineTop,
                child: Container(
                  height: _kStepperLineHeight,
                  color: AppColors.primary,
                ),
              ),
            Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Column(
                      children: [
                        SizedBox(
                          height: nodeBox,
                          child: Center(child: _node(text, i)),
                        ),
                        const SizedBox(height: AppSpace.s6),
                        Text(
                          stages[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: text.caption.copyWith(
                            color: i == index
                                ? AppColors.heading
                                : AppColors.faint,
                            fontWeight: i == index
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _node(AppText text, int i) {
    final number = formatCountAr(i + 1);
    if (i < index) {
      // مرحلة خلصت: دايرة صغيرة مليانة وعلامة صح.
      return Container(
        width: _kStepperNodeSmall,
        height: _kStepperNodeSmall,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: _kStepperCheckSize,
          color: AppColors.onAccent,
        ),
      );
    }
    if (i == index) {
      // المرحلة الحالية: أكبر عُقدة، بحدود فاتحة سميكة تبرزها.
      return Container(
        width: _kStepperNodeSize,
        height: _kStepperNodeSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
          border: Border.all(
            color: AppColors.accentSoft,
            width: _kStepperNodeBorder,
          ),
        ),
        child: Text(
          number,
          style: text.caption.copyWith(
            color: AppColors.onAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return Container(
      width: _kStepperNodeSmall,
      height: _kStepperNodeSmall,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.canvas,
        border: Border.all(
          color: AppColors.hairline,
          width: _kStepperNodeBorderThin,
        ),
      ),
      child: Text(
        number,
        style: text.caption.copyWith(color: AppColors.faint),
      ),
    );
  }
}

/// صورة المرحلة الكبيرة — وهي نفسها معرض الصور: الصور بتتسحب جواها،
/// وشارة عدد الصور فوق على الشمال والتاريخ تحت على الشمال.
class _StagePhoto extends StatefulWidget {
  const _StagePhoto({required this.urls, required this.imageFor});

  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  State<_StagePhoto> createState() => _StagePhotoState();
}

class _StagePhotoState extends State<_StagePhoto> {
  final PageController _controller = PageController();
  int _at = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final urls = widget.urls;
    if (urls.isEmpty) {
      return AspectRatio(
        aspectRatio: _kGalleryAspectRatio,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kGalleryRadius),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.accentSoft, AppColors.cardTop],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const TintedIcon(
                icon: Icons.photo_camera_outlined,
                color: AppColors.primary,
                tint: AppColors.card,
                size: _kGalleryEmptyIconSize,
              ),
              const SizedBox(height: AppSpace.s12),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.s24,
                ),
                child: Text(
                  'الورشة لسه ما رفعتش صور للمرحلة دي',
                  textAlign: TextAlign.center,
                  style: text.body.copyWith(
                    color: AppColors.heading,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: _kGalleryAspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_kGalleryRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: urls.length,
              onPageChanged: (i) => setState(() => _at = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => openPhotoViewer(
                  context,
                  urls: urls,
                  initial: i,
                  imageBuilder: widget.imageFor,
                ),
                child: widget.imageFor(urls[i]),
              ),
            ),
            PositionedDirectional(
              top: AppSpace.s10,
              start: AppSpace.s10,
              child: _PhotoChip(
                icon: Icons.photo_library_outlined,
                text: urls.length == 1
                    ? 'صورة واحدة'
                    : '${formatCountAr(_at + 1)} من ${formatCountAr(urls.length)}',
              ),
            ),
            if (urls.length > 1)
              PositionedDirectional(
                bottom: AppSpace.s10,
                end: AppSpace.s10,
                child: _PhotoChip(
                  icon: Icons.swipe_left_outlined,
                  text: 'اسحب',
                  small: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoChip extends StatelessWidget {
  const _PhotoChip({required this.icon, required this.text, this.small = false});

  final IconData icon;
  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.s8,
        vertical: AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: AppColors.proofCloseBg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: small ? 12 : 13, color: AppColors.white),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppText.of(context).label.copyWith(
              color: AppColors.white,
              fontSize: small ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// فقاعة ملاحظة الورشة، وصورة المهندس على اليمين.
class _NoteBubble extends StatelessWidget {
  const _NoteBubble({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(_kNoteRadius),
                topEnd: Radius.circular(_kNoteRadius),
                bottomEnd: Radius.circular(_kNoteRadius),
                bottomStart: Radius.circular(_kNoteTailRadius),
              ),
            ),
            child: Text(
              note,
              style: text.body.copyWith(
                color: AppColors.heading,
                height: _kNoteLineHeight,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Container(
          width: _kAvatarSize,
          height: _kAvatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: AppColors.hairline),
          ),
          child: const Icon(
            Icons.person_outline,
            size: _kAvatarIconSize,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

/// كارت عمودين: تاريخ البدء والتسليم المتوقع.
class _DatesCard extends StatelessWidget {
  const _DatesCard({required this.happened, required this.expected});

  final String happened;
  final String expected;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    Widget col(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.caption.copyWith(color: AppColors.faint),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: text.cardTitle.copyWith(color: AppColors.heading),
            ),
          ),
        ],
      ),
    );
    return SurfaceCard(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            col('تاريخ البدء', happened.isEmpty ? 'لم تبدأ بعد' : happened),
            const VerticalDivider(
              width: AppSpace.s16,
              thickness: 1,
              color: AppColors.hairline,
            ),
            col(
              'التسليم المتوقع',
              expected.isEmpty ? 'لم يُحدد بعد' : expected,
            ),
          ],
        ),
      ),
    );
  }
}


