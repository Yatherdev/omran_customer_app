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
      bottomNavigationBar: _ChatBar(requestId: requestId),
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
    final text = AppText.of(context);
    final width = MediaQuery.sizeOf(context).width;
    // على التابلت المحتوى بيتوسّط بعرض مقروء.
    final side = width >= 640 ? (width - 620) / 2 : AppSpace.s16;
    const bottomSpace = 96.0;
    final happened = formatDateAr(stage.happenedOn);
    final expected = formatDateAr(stage.expectedOn);
    final note = (stage.note ?? '').trim();

    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        side,
        AppSpace.s10,
        side,
        bottomSpace,
      ),
      children: [
        _StagePills(stages: stages, index: index),
        const SizedBox(height: AppSpace.s12),
        _StagePhoto(urls: urls, imageFor: imageFor, date: happened),
        if (note.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          Text(
            'ملاحظات ورشة ${stage.title}',
            style: text.pageTitle.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.s10),
          _NoteBubble(note: note),
        ],
        if (happened.isNotEmpty || expected.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s14),
          _DatesCard(happened: happened, expected: expected),
        ],
        if (stage.delayReason != null &&
            stage.delayReason!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _card(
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
                    'سبب التأخير: ${stage.delayReason!.trim()}',
                    style: text.body.copyWith(
                      color: AppColors.error,
                      height: 1.7,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.s16),
        Text(
          'توثيق المرحلة',
          style: text.pageTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.s10),
        if (urls.isEmpty)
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
                    style: text.body.copyWith(
                      color: AppColors.heading,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          _Thumbs(urls: urls, imageFor: imageFor),
        const SizedBox(height: AppSpace.s12),
        Text(
          'الصور والملاحظات بتتحدّث أول ما الورشة تنزّلها',
          style: text.label.copyWith(color: AppColors.faint, height: 1.6),
        ),
      ],
    );
  }
}

/// شريط المراحل: بليل رمادي فاتح، المرحلة الحالية بليل عنبري متدرج
/// والباقي نص باهت، وبينهم سهم صغير.
class _StagePills extends StatelessWidget {
  const _StagePills({required this.stages, required this.index});

  final List<ProductionStage> stages;
  final int index;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          for (var i = 0; i < stages.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.s2,
                ),
                child: Icon(
                  Icons.chevron_left,
                  size: 15,
                  color: AppColors.faint,
                ),
              ),
            Expanded(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.s8,
                  vertical: AppSpace.s8,
                ),
                decoration: BoxDecoration(
                  gradient: i == index
                      ? const LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [AppColors.amberSoft, AppColors.amberDeep],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '${formatCountAr(i + 1)}. ${stages[i].title}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.label.copyWith(
                    color: i == index ? AppColors.onPrimary : AppColors.faint,
                    fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صورة المرحلة الكبيرة: شارة عدد الصور فوق على الشمال، والتاريخ تحت على الشمال.
class _StagePhoto extends StatelessWidget {
  const _StagePhoto({
    required this.urls,
    required this.imageFor,
    required this.date,
  });

  final List<String> urls;
  final StageImageBuilder imageFor;
  final String date;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) {
      return Container(
        height: 210,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [AppColors.amberTint, AppColors.canvasBottom],
          ),
        ),
        child: const Center(
          child: TintedIcon(
            icon: Icons.photo_camera_outlined,
            color: AppColors.amberDeep,
            tint: AppColors.card,
            size: 46,
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () => openPhotoViewer(
                context,
                urls: urls,
                initial: 0,
                imageBuilder: imageFor,
              ),
              child: imageFor(urls[0]),
            ),
            PositionedDirectional(
              top: AppSpace.s10,
              start: AppSpace.s10,
              child: _PhotoChip(
                icon: Icons.photo_library_outlined,
                text: urls.length == 1
                    ? 'صورة واحدة'
                    : '${formatCountAr(urls.length)} صور',
              ),
            ),
            if (date.isNotEmpty)
              PositionedDirectional(
                bottom: AppSpace.s10,
                start: AppSpace.s10,
                child: _PhotoChip(
                  icon: Icons.calendar_today_outlined,
                  text: date,
                  small: true,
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
        color: const Color(0x8C1B1408),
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
                topStart: Radius.circular(16),
                topEnd: Radius.circular(16),
                bottomEnd: Radius.circular(16),
                bottomStart: Radius.circular(4),
              ),
            ),
            child: Text(
              note,
              style: text.body.copyWith(color: AppColors.heading, height: 1.8),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: AppColors.hairline),
          ),
          child: const Icon(
            Icons.person_outline,
            size: 20,
            color: AppColors.amberDeep,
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
            style: text.label.copyWith(color: AppColors.faint, fontSize: 11),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: text.body.copyWith(
                color: AppColors.heading,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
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

class _Thumbs extends StatelessWidget {
  const _Thumbs({required this.urls, required this.imageFor});
  final List<String> urls;
  final StageImageBuilder imageFor;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // تلات صور في الشاشة، والرابعة بتقول كام صورة كمان.
    final shown = urls.length > 3 ? 3 : urls.length;
    final extra = urls.length - shown;
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: shown,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s10),
        itemBuilder: (_, i) {
          final last = i == shown - 1 && extra > 0;
          return GestureDetector(
            onTap: () => openPhotoViewer(
              context,
              urls: urls,
              initial: i,
              imageBuilder: imageFor,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    imageFor(urls[i]),
                    if (last)
                      Container(
                        color: const Color(0x99120D05),
                        alignment: Alignment.center,
                        child: Text(
                          '+${formatCountAr(extra)} صورة',
                          style: text.label.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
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
        child: AmberGradientButton(
          label: 'تواصل مع المهندس الفني',
          icon: Icons.chat_bubble_outline,
          onPressed: () => _openChat(context, ref),
        ),
      ),
    );
  }
}
