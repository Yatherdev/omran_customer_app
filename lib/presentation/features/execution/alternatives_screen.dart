import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/execution_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/catalog_cards.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _alternativesProvider = FutureProvider.family<
    ({List<CatalogColor> chosen, List<CatalogColor> options}), String>(
  (ref, requestId) async {
    final requests = ref.watch(requestRepositoryProvider);
    final catalog = ref.watch(catalogRepositoryProvider);
    final choices = await requests.fetchMaterialChoices(requestId);
    final chosenIds = {for (final c in choices) c.colorId};
    final makerIds = {for (final c in choices) c.manufacturerId};

    // Alternatives: approved colors from the same manufacturers, minus
    // the ones already chosen. Falls back to all approved colors when the
    // request has no material choice yet (e.g. expert asked for options).
    final all = await catalog.fetchAllColors();
    final scoped = makerIds.isEmpty
        ? all
        : all.where((c) => makerIds.contains(c.manufacturerId)).toList();
    return (
      chosen: [for (final c in all) if (chosenIds.contains(c.id)) c],
      options: [
        for (final c in scoped)
          if (!chosenIds.contains(c.id)) c,
      ],
    );
  },
);

Color? _hex(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? null : Color(v);
}

/// C22 بدائل الخامة غير المتاحة [p30]: alternative colors with swatches.
/// Adopting one sends a change request - a new quote version is issued by
/// the expert, never a silent swap.
class AlternativesScreen extends ConsumerWidget {
  const AlternativesScreen({super.key, required this.requestId});

  final String requestId;

  Future<void> _pick(BuildContext context, WidgetRef ref, CatalogColor alt) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اختيار البديل'),
        content: Text('هتبعت طلب تغيير لـ «${alt.nameAr}». الخبير هيحسب الأثر على السعر وهيجيلك عرض جديد.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('اختار'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final chosen = ref
        .read(_alternativesProvider(requestId))
        .valueOrNull
        ?.chosen
        .firstOrNull;
    final desc = chosen == null
        ? 'عايز أغيّر الخامة لـ ${alt.nameAr} (${alt.code})'
        : 'استبدال ${chosen.nameAr} (${chosen.code}) بـ ${alt.nameAr} (${alt.code})';
    try {
      await ref.read(executionRepositoryProvider).createChangeRequest(
            requestId: requestId,
            description: desc,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('اتبعت طلب التغيير، الخبير هيحسب الفرق'),
          ),
        );
        Navigator.of(context).maybePop();
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_alternativesProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('بدائل مقترحة')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل البدائل',
          onRetry: () => ref.invalidate(_alternativesProvider(requestId)),
        ),
        data: (d) {
          if (d.options.isEmpty) {
            return const AppEmptyState(
              title: 'مفيش بدائل دلوقتي',
              message: 'الخبير هيقترح بدائل لو خامتك مش متاحة',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (d.chosen.isNotEmpty) ...[
                AppCard(
                  color: AppColors.clay100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('خامتك الحالية', style: AppText.section),
                      const SizedBox(height: AppSpacing.x2),
                      for (final c in d.chosen)
                        Text(
                          '${c.nameAr} · ${c.code}',
                          style: AppText.bodyMedium,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
              ],
              Text('اختار البديل', style: AppText.section),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'الفرق في السعر هيظهر في العرض الجديد بعد موافقة الخبير.',
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpacing.x3),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.x3,
                  crossAxisSpacing: AppSpacing.x3,
                  childAspectRatio: 0.72,
                ),
                itemCount: d.options.length,
                itemBuilder: (_, i) {
                  final c = d.options[i];
                  return ColorSwatchTile(
                    name: c.nameAr,
                    code: c.code,
                    swatchColor: _hex(c.hex),
                    imageUrl: c.swatchPath == null
                        ? null
                        : c.swatchPath!.startsWith('http')
                            ? c.swatchPath!
                            : null,
                    onTap: () => _pick(context, ref, c),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.x6),
            ],
          );
        },
      ),
    );
  }
}
