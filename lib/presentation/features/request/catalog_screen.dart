import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../theme/app_icons.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/catalog_cards.dart';
import '../../widgets/feedback.dart';

final _catalogProvider = FutureProvider.family<
    ({String name, List<CatalogColor> colors}), String>((ref, makerId) async {
  final repo = ref.watch(catalogRepositoryProvider);
  final makers = await repo.fetchManufacturers();
  final maker = makers.where((m) => m.id == makerId).firstOrNull;
  final colors = await repo.fetchColors(makerId);
  return (name: maker?.name ?? '', colors: colors);
});

const _filters = [
  ('الكل', null),
  ('خشبي', 'خشب'),
  ('رخامي', 'رخام'),
  ('سادة', 'سادة'),
];

/// C26 Factory catalog [p19]: color swatch grid with wood/marble/plain
/// filters and search. Screen colors are approximate - sample banner shown.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({
    super.key,
    required this.requestId,
    required this.manufacturerId,
  });

  final String requestId;
  final String manufacturerId;

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String? _textureFilter;
  String _search = '';

  bool _matches(CatalogColor c) {
    if (_textureFilter != null) {
      final hay = '${c.texture ?? ''} ${c.finish ?? ''}';
      if (!hay.contains(_textureFilter!)) return false;
    }
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      if (!c.nameAr.toLowerCase().contains(q) &&
          !c.code.toLowerCase().contains(q)) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_catalogProvider(widget.manufacturerId));

    return Scaffold(
      appBar: AppBar(title: Text(data.valueOrNull?.name ?? 'الكتالوج')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الألوان',
          onRetry: () => ref.invalidate(_catalogProvider(widget.manufacturerId)),
        ),
        data: (d) {
          final colors = d.colors.where(_matches).toList();
          return Column(
            children: [
              // Approximate-colors banner (spec: never claim accuracy).
              Container(
                width: double.infinity,
                color: AppColors.orangeChipBg,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x2,
                ),
                child: Text(
                  'ألوان الشاشة تقريبية، تقدر تطلب عينة حقيقية',
                  style: AppText.caption.copyWith(color: AppColors.orangeChipText),
                  textAlign: TextAlign.center,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x4,
                  AppSpacing.x3,
                  AppSpacing.x4,
                  0,
                ),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'دوّر بالاسم أو الكود',
                    prefixIcon: AppIcon(OmranIcons.search, size: 20),
                  ),
                  onChanged: (v) => setState(() => _search = v.trim()),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x4,
                    vertical: AppSpacing.x2,
                  ),
                  children: [
                    for (final (label, tex) in _filters)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.x2),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: _textureFilter == tex,
                          onSelected: (_) =>
                              setState(() => _textureFilter = tex),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: colors.isEmpty
                    ? const AppEmptyState(
                        title: 'مفيش ألوان مطابقة',
                        message: 'جرّب فلتر تاني أو بحث مختلف',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(AppSpacing.x4),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.x3,
                          crossAxisSpacing: AppSpacing.x3,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: colors.length,
                        itemBuilder: (_, i) {
                          final c = colors[i];
                          return ColorSwatchTile(
                            name: c.nameAr,
                            code: c.code,
                            imageUrl: c.swatchPath == null
                                ? null
                                : c.swatchPath!.startsWith('http')
                                    ? c.swatchPath!
                                    : null,
                            swatchColor: _hex(c.hex),
                            fromPrice: c.boardPrice == null
                                ? null
                                : 'يبدأ من ${formatEgp(c.boardPrice)}',
                            onTap: () => context.push(
                              '/request/${widget.requestId}/color/${c.id}',
                              extra: c,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppButton(
            label: 'التالي: التفاصيل',
            onPressed: () =>
                context.push('/request/${widget.requestId}/details'),
          ),
        ),
      ),
    );
  }
}

Color? _hex(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? null : Color(v);
}
