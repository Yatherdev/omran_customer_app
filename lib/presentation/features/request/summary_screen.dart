import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/enums.dart' show paintTierLabel;
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/photo_slot.dart';
import '../../widgets/app_image.dart';

class _Summary {
  const _Summary({
    required this.request,
    required this.photos,
    required this.choices,
    required this.categoryName,
    required this.workType,
    required this.workSubtype,
  });

  final Map<String, dynamic> request;
  final List<SlotPhoto> photos;
  final List<({MaterialChoice choice, String maker, String color, int tier})> choices;
  final String categoryName;
  final String workType;
  final String? workSubtype;
}

final _summaryProvider = FutureProvider.family<_Summary, String>(
  (ref, requestId) async {
    final requests = ref.watch(requestRepositoryProvider);
    final catalog = ref.watch(catalogRepositoryProvider);
    final request = await requests.fetchRequest(requestId);
    if (request == null) throw StateError('request gone');
    final categoryName =
        (request['categories'] as Map?)?['name_ar'] as String? ?? '';

    final photoRows = await requests.fetchPhotos(requestId);
    final photos = <SlotPhoto>[
      for (final p in photoRows)
        SlotPhoto(
          imageUrl: await catalog.signedUrl('request-media', p.storagePath),
          note: p.note,
        ),
    ];

    final choices = await requests.fetchMaterialChoices(requestId);
    final makers = await catalog.fetchManufacturers();
    final makerById = {for (final m in makers) m.id: m};
    final allColors = await catalog.fetchAllColors();
    final colorById = {for (final c in allColors) c.id: c};

    return _Summary(
      request: request,
      photos: photos,
      categoryName: categoryName,
      workType: request['work_type'] as String? ?? '',
      workSubtype: request['work_subtype'] as String?,
      choices: [
        for (final ch in choices)
          (
            choice: ch,
            maker: makerById[ch.manufacturerId]?.name ?? '...',
            color: colorById[ch.colorId]?.nameAr ?? '...',
            tier: makerById[ch.manufacturerId]?.priceTier ?? 1,
          ),
      ],
    );
  },
);

String _workTypeLabel(String dbValue) => switch (dbValue) {
      'counter' => 'كونتر',
      'upholstery' => 'كبس',
      'painting' => 'دهانات',
      _ => dbValue,
    };

/// C28 Summary and send [p22]: review photos + material choices, then
/// submit-request. Indicative range is hidden unless the flag is on.
class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key, required this.requestId});

  final String requestId;

  Future<void> _send(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ابعت الطلب للخبير؟'),
        content: const Text('مراجعة الخبير وعرض السعر مجانيين'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ابعت'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(requestRepositoryProvider).submit(requestId);
      if (context.mounted) {
        context.pushReplacement('/request/$requestId/sent');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نبعت الطلب دلوقتي، حاول تاني')),
        );
      }
    }
  }

  Future<void> _deleteChoice(
    BuildContext context,
    WidgetRef ref,
    String choiceId,
  ) async {
    await ref.read(requestRepositoryProvider).deleteMaterialChoice(choiceId);
    ref.invalidate(_summaryProvider(requestId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(_summaryProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('راجع طلبك')),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الملخص',
          onRetry: () => ref.invalidate(_summaryProvider(requestId)),
        ),
        data: (s) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'صور مرجعية ${s.photos.length} · ${s.categoryName}',
                    style: AppText.section,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/request/$requestId/photos'),
                  child: const Text('تعديل'),
                ),
              ],
            ),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final p in s.photos)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.x2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.tile),
                        child: SizedBox(
                          width: 96,
                          height: 96,
                          child: p.imageUrl == null
                              ? Container(color: AppColors.oak200)
                              : AppImage(url: p.imageUrl!, memCacheWidth: 288),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.x3),
              child: Row(
                children: [
                  const Icon(Icons.handyman_outlined,
                      color: AppColors.textBrown),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Text(
                      'نوع الشغل: ${_workTypeLabel(s.workType)}'
                      '${s.workSubtype == null ? '' : ' · ${paintTierLabel(s.workSubtype)}'}',
                      style: AppText.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (s.workType != 'painting') ...[
              const SizedBox(height: AppSpacing.x4),
              Row(
                children: [
                  Expanded(
                    child: Text('الخامات المختارة', style: AppText.section),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.push('/request/$requestId/factory'),
                    child: const Text('تعديل'),
                  ),
                ],
              ),
              if (s.choices.isEmpty)
                Text('مفيش خامات مختارة', style: AppText.caption)
              else
                for (final ch in s.choices)
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.x3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${ch.color} · ${ch.maker}',
                            style: AppText.bodyMedium,
                          ),
                        ),
                        Text('\$' * ch.tier, style: AppText.caption),
                        if (ch.choice.sampleRequested) ...[
                          const SizedBox(width: AppSpacing.x2),
                          const Icon(Icons.science_outlined,
                              size: 16, color: AppColors.textBrown),
                        ],
                        IconButton(
                          icon: const Icon(Icons.close,
                              size: 18, color: AppColors.clay700),
                          tooltip: 'حذف الاختيار',
                          onPressed: () => _deleteChoice(context, ref, ch.choice.id),
                        ),
                      ],
                    ),
                  ),
            ],
            const SizedBox(height: AppSpacing.x4),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.x3),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      color: AppColors.textBrown),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Text(
                      'أضف صور المكان، اختياري',
                      style: AppText.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.push('/request/$requestId/place-photos'),
                    child: const Text('أضفها'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x6),
            AppButton(
              label: 'ابعت للخبير مجاناً',
              style: AppButtonStyle.bright,
              onPressed: () => _send(context, ref),
            ),
            const SizedBox(height: AppSpacing.x4),
            Center(
              child: TextButton(
                onPressed: () =>
                    context.push('/request/$requestId/details'),
                child: const Text('تعديل التفاصيل'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


