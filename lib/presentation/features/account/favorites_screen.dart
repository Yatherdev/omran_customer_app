import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/account_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/feedback.dart';
import 'account_scaffold.dart';
import '../../../data/realtime_db_tick.dart';

/// المفضلة [spec 12f]: saved products grid + approved empty state.

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(_favoritesProvider);
    return AccountScaffold(
      title: 'المفضلة',
      child: favs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل المفضلة',
          onRetry: () => ref.invalidate(_favoritesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return AccountEmptyState(
              icon: Icons.favorite_border,
              title: 'مفيش حاجة في المفضلة',
              message: 'المنتجات اللي تحبها هتظهر هنا عشان ترجع لها بسرعة.',
              actionLabel: 'اتفرج على المنتجات',
              onAction: () => context.go('/home'),
              footer: 'الأسعار بتتأكد في العرض النهائي.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.x3,
                crossAxisSpacing: AppSpacing.x3,
                childAspectRatio: 0.75,
                children: [
                  for (final f in items)
                    _FavoriteCard(item: f),
                ],
              ),
              const SizedBox(height: AppSpacing.x4),
              Text(
                'الأسعار بتتأكد في العرض النهائي.',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

final _favoritesProvider = FutureProvider(
  (ref) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(accountRepositoryProvider).fetchFavorites();
  },
);

class _FavoriteCard extends ConsumerWidget {
  const _FavoriteCard({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AccountCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.oak100,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.chair_outlined,
                  size: 40,
                  color: AppColors.oak400,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.title ?? item.itemKey,
                    style: AppText.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.favorite,
                    size: 18,
                    color: AppColors.clay700,
                  ),
                  onPressed: () async {
                    await ref
                        .read(accountRepositoryProvider)
                        .removeFavorite(item.id);
                    ref.invalidate(_favoritesProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('اتشال من المفضلة')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

