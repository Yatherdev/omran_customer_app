import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/catalog_cards.dart';
import '../../widgets/feedback.dart';

final _categoriesProvider = FutureProvider(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

/// C4 Category [p16]: step 1 of 5. Picking a category creates a server
/// draft and opens the photo slots screen (C24).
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
    final categories = ref.watch(_categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('اعملها عمران؟')),
      body: SafeArea(
        child: categories.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل الأقسام',
            onRetry: () => ref.invalidate(_categoriesProvider),
          ),
          data: (items) => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Text('إيه اللي عايز تعمله؟', style: AppText.section),
              Text('الخطوة 1 من 5', style: AppText.caption),
              const SizedBox(height: AppSpacing.x4),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.x3,
                  crossAxisSpacing: AppSpacing.x3,
                  childAspectRatio: 0.85,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final c = items[i];
                  return CategoryCard(
                    name: c.nameAr,
                    onTap: () => _pick(context, ref, c.id),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
