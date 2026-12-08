import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/account_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/feedback.dart';
import 'account_scaffold.dart';
import '../../../data/realtime_db_tick.dart';

/// المفضلة [spec 12f]: saved products grid + approved empty state.

class WarrantiesScreen extends ConsumerWidget {
  const WarrantiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warranties = ref.watch(_warrantiesProvider);
    return AccountScaffold(
      title: 'ضماناتي',
      child: warranties.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الضمانات',
          onRetry: () => ref.invalidate(_warrantiesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return AccountEmptyState(
              icon: Icons.verified_outlined,
              title: 'مفيش ضمانات مسجلة',
              message: 'لما تشتري منتج بضمان، الضمان هيتسجل هنا لوحده.',
              actionLabel: 'شوف طلباتي',
              onAction: () => context.go('/requests'),
              footer:
                  'الضمان بيمشي من تاريخ الشراء. لو خلص، تقدر تطلب صيانة مدفوعة من نفس الزرار.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              for (final w in items) ...[
                AccountCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.sage100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.verified_outlined,
                              color: AppColors.sage700,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x3),
                          Expanded(
                            child: Text(
                              w.productName,
                              style: AppText.section,
                            ),
                          ),
                          _StatusChip(active: w.isActive),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoBox(
                              label: 'تاريخ الشراء',
                              value: _fmt(w.purchasedAt),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Expanded(
                            child: _InfoBox(
                              label: 'تاريخ الانتهاء',
                              value: _fmt(w.expiresAt),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              context.push('/account/complaint?kind=صيانة'),
                          child: const Text('طلب صيانة'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              Text(
                'الضمان بيمشي من تاريخ الشراء. لو خلص، تقدر تطلب صيانة مدفوعة من نفس الزرار.',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  static String _fmt(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '-' : DateFormat('d MMM y', 'ar').format(d);
  }
}

final _warrantiesProvider = FutureProvider(
  (ref) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(accountRepositoryProvider).fetchWarranties();
  },
);

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.sage100 : AppColors.clay100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'سارية' : 'منتهية',
        style: AppText.caption.copyWith(
          color: active ? AppColors.sage700 : AppColors.clay700,
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 2),
          Text(value, style: AppText.bodyMedium),
        ],
      ),
    );
  }
}

