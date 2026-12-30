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
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/app_feedback.dart';
import '../payment/payment_data.dart';
import 'journey_shared.dart';
import 'production_data.dart';
import '../../../core/app_failure.dart';

part 'stage_detail_pills.dart';
part 'stage_detail_gallery.dart';
part 'stage_detail_cards.dart';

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
String _stagePageTitle(
  AppLocalizations l10n,
  Map<String, dynamic>? loaded,
  String stageKey,
) {
  final title = loaded == null
      ? null
      : buildStages(loaded).where((s) => s.key == stageKey).firstOrNull?.key;
  return title == null
      ? l10n.prodStageDetails
      : l10n.prodStageDetailsOf(stageTitleFor(l10n, title));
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
    final pageTitle = _stagePageTitle(
      AppLocalizations.of(context),
      async.valueOrNull,
      stageKey,
    );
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
          loading: () => AppLoadingBar(
            label: AppLocalizations.of(context).prodLoadingStage,
            onRetry: () => ref.invalidate(orderStagesProvider(requestId)),
          ),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_stage'),
            title: AppLocalizations.of(context).prodCannotLoadStage,
            onRetry: () => ref.invalidate(orderStagesProvider(requestId)),
          ),
          data: (data) {
            final stages = buildStages(data);
            final index = stages.indexWhere((s) => s.key == stageKey);
            if (index < 0) {
              return AppEmptyState(
                title: AppLocalizations.of(context).prodStageMissing,
                message: AppLocalizations.of(context).prodStageNotInRequest,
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
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
    final happened = f.date(stage.happenedOn);
    final expected = f.date(stage.expectedOn);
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
          _StageNoteSection(
            stageTitle: stageTitleFor(AppLocalizations.of(context), stage.key),
            note: note,
          ),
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
