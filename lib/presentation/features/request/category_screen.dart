import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/catalog_cards.dart';
import '../../widgets/feedback.dart';

final _categoriesProvider = FutureProvider(
  (ref) async {
    final repo = ref.watch(catalogRepositoryProvider);
    final items = await repo.fetchCategories();
    // Sign catalog-media paths once; http(s) values pass through.
    final urls = <String, String?>{};
    for (final c in items) {
      final path = c.imagePath;
      if (path == null || path.isEmpty) continue;
      urls[c.id] = path.startsWith('http')
          ? path
          : await repo.signedUrl('catalog-media', path);
    }
    return (items: items, urls: urls);
  },
);

/// C4 Category [p16]: step 1 of 5. Picking a category creates a server
/// draft and opens the photo slots screen (C24). Rectangular row cards.
class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  Future<void> _pick(BuildContext context, WidgetRef ref, String categoryId) async {
    try {
      final requestId = await ref
          .read(requestRepositoryProvider)
          .createDraft(categoryId: categoryId);
      if (context.mounted) context.push('/request/$requestId/photos');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نبدأ الطلب دلوقتي، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('اعملها بكام؟')),
      body: SafeArea(
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل الأقسام',
            onRetry: () => ref.invalidate(_categoriesProvider),
          ),
          data: (d) => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Text('إيه اللي عايز تعمله؟', style: AppText.section),
              const SizedBox(height: AppSpacing.x1),
              Text('الخطوة 1 من 5', style: AppText.caption),
              const SizedBox(height: AppSpacing.x2),
              // 5-step progress bar per spec.
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: const LinearProgressIndicator(
                  value: 0.2,
                  minHeight: 5,
                  backgroundColor: AppColors.oak200,
                  valueColor: AlwaysStoppedAnimation(AppColors.buttonBrown),
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              for (final c in d.items) ...[
                CategoryRowCard(
                  name: c.nameAr,
                  imageUrl: d.urls[c.id],
                  onTap: () => _pick(context, ref, c.id),
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
