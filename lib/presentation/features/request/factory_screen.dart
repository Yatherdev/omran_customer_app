import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/catalog_cards.dart';
import '../../widgets/feedback.dart';

/// C25 kind filters. Upholstery requests only see fabric; counter
/// requests never see fabric catalogs.
const _kindFilters = [
  ('الكل', null),
  ('كونتر', 'countertop'),
  ('MDF', 'mdf'),
  ('قشرة', 'veneer'),
  ('أكريليك', 'acrylic'),
  ('قماش', 'fabric'),
];

/// Work type of the request drives which material kinds are offered:
/// counter -> everything except fabric; upholstery -> fabric only.
final _workTypeProvider = FutureProvider.family<String?, String>(
  (ref, requestId) async {
    final request =
        await ref.watch(requestRepositoryProvider).fetchRequest(requestId);
    return request?['work_type'] as String?;
  },
);

final _catalogProvider = FutureProvider(
  (ref) async {
    final repo = ref.watch(catalogRepositoryProvider);
    final manufacturers = await repo.fetchManufacturers();
    final colors = await repo.fetchAllColors();
    return (manufacturers: manufacturers, colors: colors);
  },
);

/// C25 Choose factory [p18]: approved manufacturers with kind filter.
/// Manufacturers with zero approved colors are hidden (spec rule).
class FactoryScreen extends ConsumerStatefulWidget {
  const FactoryScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<FactoryScreen> createState() => _FactoryScreenState();
}

class _FactoryScreenState extends ConsumerState<FactoryScreen> {
  String? _kind;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_catalogProvider);
    final workType = ref.watch(_workTypeProvider(widget.requestId)).valueOrNull;

    // Allowed kinds for this request's work type.
    final allowedKinds = switch (workType) {
      'upholstery' => const {'fabric'},
      'counter' => const {
          'countertop',
          'mdf',
          'veneer',
          'acrylic',
          'other',
        },
      _ => null,
    };
    final filters = _kindFilters
        .where((f) =>
            f.$2 == null ||
            allowedKinds == null ||
            allowedKinds.contains(f.$2))
        .toList();
    // Single-kind requests (upholstery) skip the chip row entirely; a
    // stale chip selection outside the allowed set falls back to "all".
    final kindAllowed =
        _kind == null || allowedKinds == null || allowedKinds.contains(_kind);
    final effectiveKind = allowedKinds != null && allowedKinds.length == 1
        ? allowedKinds.first
        : (kindAllowed ? _kind : null);

    return Scaffold(
      appBar: AppBar(
        title: Text(workType == 'upholstery' ? 'اختار القماش' : 'اختار الخامة'),
      ),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل المصانع',
          onRetry: () => ref.invalidate(_catalogProvider),
        ),
        data: (d) {
          final byMaker = <String, List<CatalogColor>>{};
          for (final c in d.colors) {
            byMaker.putIfAbsent(c.manufacturerId, () => []).add(c);
          }
          final makers = d.manufacturers
              .where((m) =>
                  (effectiveKind == null || m.kind == effectiveKind) &&
                  (allowedKinds == null || allowedKinds.contains(m.kind)) &&
                  (byMaker[m.id]?.isNotEmpty ?? false))
              .toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (filters.length > 2)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (label, kind) in filters) ...[
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.x2),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _kind == kind,
                            onSelected: (_) => setState(() => _kind = kind),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.x4),
              if (makers.isEmpty)
                const AppEmptyState(
                  title: 'مفيش خامات متاحة دلوقتي',
                  message: 'جرّب قسم تاني أو تابع من غير خامات',
                )
              else
                for (final m in makers) ...[
                  Builder(
                    builder: (_) {
                      final colors = byMaker[m.id] ?? [];
                      return FactoryCard(
                        name: m.name,
                        colorCount: colors.length,
                        priceTier: m.priceTier,
                        catalogYear: m.catalogYear,
                        sampleColors: [
                          for (final c in colors.take(5))
                            _hexColor(c.hex) ?? AppColors.oak300,
                        ],
                        onTap: () => context.push(
                          '/request/${widget.requestId}/catalog/${m.id}',
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.x3),
                ],
              const SizedBox(height: AppSpacing.x4),
              Text(
                'فئة السعر للمقارنة. السعر الفعلي في عرض الخبير',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x4),
              AppButton(
                label: 'بدون اختيار الآن',
                style: AppButtonStyle.outline,
                onPressed: () =>
                    context.push('/request/${widget.requestId}/details'),
              ),
            ],
          );
        },
      ),
    );
  }
}

Color? _hexColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? null : Color(v);
}
