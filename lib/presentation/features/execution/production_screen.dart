import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/execution_repository.dart';
import '../../../data/models.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/app_image.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _productionProvider = FutureProvider.family<
    ({List<ProductionStage> stages, List<ProductionPhoto> photos}), String>(
  (ref, requestId) =>
      ref.watch(executionRepositoryProvider).fetchProduction(requestId),
);

String stageStatusLabel(String s) => switch (s) {
      'done' => 'اكتمل',
      'active' => 'جاري',
      'delayed' => 'متأخر',
      _ => 'لسه',
    };

/// C14 متابعة التصنيع [p36]: ETA, progress, stage timeline with per-stage
/// photo counts. Tap-through to C20 stage photos.
class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_productionProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('تصنيع طلبك')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل حالة التصنيع',
          onRetry: () => ref.invalidate(_productionProvider(requestId)),
        ),
        data: (d) {
          if (d.stages.isEmpty) {
            return const AppEmptyState(
              title: 'لسه التصنيع ما بدأش',
              message: 'أول ما الخبير يبدأ هتشوف المراحل هنا',
            );
          }
          final done = d.stages.where((s) => s.status == 'done').length;
          final progress = done / d.stages.length;
          final eta = d.stages
              .map((s) => s.eta)
              .whereType<String>()
              .fold<String?>(null, (a, b) => a == null || b.compareTo(a) > 0 ? b : a);
          final delayed = d.stages.where((s) => s.status == 'delayed');

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (eta != null)
                AppCard(
                  child: Row(
                    children: [
                      const Icon(Icons.event_outlined,
                          color: AppColors.textBrown),
                      const SizedBox(width: AppSpacing.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('التسليم المتوقع', style: AppText.caption),
                            Text(
                              DateFormat('d MMMM y', 'ar')
                                  .format(DateTime.parse(eta)),
                              style: AppText.section,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.x4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.oak200,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.sage600),
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                '$done من ${d.stages.length} مراحل اكتملت',
                style: AppText.caption,
              ),
              if (delayed.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.x3),
                for (final s in delayed)
                  AppCard(
                    color: AppColors.clay100,
                    child: Row(
                      children: [
                        const Icon(Icons.schedule,
                            color: AppColors.clay700),
                        const SizedBox(width: AppSpacing.x2),
                        Expanded(
                          child: Text(
                            '${s.nameAr} متأخرة'
                            '${s.delayReason?.isNotEmpty == true ? ' - ${s.delayReason}' : ''}',
                            style: AppText.bodyMedium
                                .copyWith(color: AppColors.clay700),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.x4),
              for (final s in d.stages) ...[
                _StageRow(
                  stage: s,
                  photoCount: d.photos
                      .where((p) => p.stageId == s.id)
                      .length,
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              const SizedBox(height: AppSpacing.x2),
              FilledButton.icon(
                onPressed: () =>
                    context.push('/request/$requestId/production/photos'),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('صور مراحل التصنيع'),
              ),
              const SizedBox(height: AppSpacing.x6),
            ],
          );
        },
      ),
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.photoCount});

  final ProductionStage stage;
  final int photoCount;

  @override
  Widget build(BuildContext context) {
    final done = stage.status == 'done';
    final active = stage.status == 'active';
    final delayed = stage.status == 'delayed';
    final color = done
        ? AppColors.sage700
        : delayed
            ? AppColors.clay700
            : active
                ? AppColors.accentGold
                : AppColors.oak400;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              done
                  ? Icons.check
                  : delayed
                      ? Icons.schedule
                      : Icons.radio_button_unchecked,
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stage.nameAr, style: AppText.bodyMedium),
                if (stage.customerNote?.isNotEmpty == true)
                  Text(stage.customerNote!, style: AppText.caption),
                if (stage.completedAt != null)
                  Text(
                    DateFormat('d MMM', 'ar')
                        .format(DateTime.parse(stage.completedAt!)),
                    style: AppText.tiny,
                  ),
              ],
            ),
          ),
          if (photoCount > 0)
            Text('$photoCount صور', style: AppText.tiny),
          const SizedBox(width: AppSpacing.x2),
          Text(stageStatusLabel(stage.status),
              style: AppText.tiny.copyWith(color: color)),
        ],
      ),
    );
  }
}

final _signedUrlProvider = FutureProvider.family<String, String>(
  (ref, path) =>
      ref.watch(catalogRepositoryProvider).signedUrl('request-media', path),
);

/// C20 مراحل التصنيع بالصور [p37]: timeline of stages, each with its
/// published photos (signed URLs, cached).
class ProductionPhotosScreen extends ConsumerWidget {
  const ProductionPhotosScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_productionProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('صور التصنيع')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الصور',
          onRetry: () => ref.invalidate(_productionProvider(requestId)),
        ),
        data: (d) {
          if (d.photos.isEmpty) {
            return const AppEmptyState(
              title: 'لسه مفيش صور',
              message: 'الصور بتتنشر بعد مراجعة الجودة',
            );
          }
          final stageName = {
            for (final s in d.stages) s.id: s.nameAr,
          };
          // Group photos by stage preserving order.
          final groups = <String?, List<ProductionPhoto>>{};
          for (final p in d.photos) {
            groups.putIfAbsent(p.stageId, () => []).add(p);
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              for (final entry in groups.entries) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.x1,
                    bottom: AppSpacing.x2,
                  ),
                  child: Text(
                    entry.key == null
                        ? 'صور عامة'
                        : stageName[entry.key] ?? 'مرحلة',
                    style: AppText.section,
                  ),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppSpacing.x3,
                    crossAxisSpacing: AppSpacing.x3,
                  ),
                  itemCount: entry.value.length,
                  itemBuilder: (_, i) =>
                      _ProdPhoto(photo: entry.value[i]),
                ),
                const SizedBox(height: AppSpacing.x4),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ProdPhoto extends ConsumerWidget {
  const _ProdPhoto({required this.photo});

  final ProductionPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(_signedUrlProvider(photo.storagePath)).valueOrNull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: Container(
        color: AppColors.oak200,
        child: url == null
            ? const Center(child: CircularProgressIndicator())
            : AppImage(url: url),
      ),
    );
  }
}
