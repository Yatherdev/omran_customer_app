import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _availProvider = FutureProvider.family<QuoteVersion?, String>(
  (ref, requestId) async {
    final q = await ref
        .watch(quoteRepositoryProvider)
        .fetchQuoteForRequest(requestId);
    return q?.version;
  },
);

/// C8 Availability and feasibility [p29]: per item two separate chips
/// with reason. «طلب التأكد النهائي» neither books nor contracts.
class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<AvailabilityScreen> createState() =>
      _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen> {
  bool _busy = false;
  bool _requested = false;

  Future<void> _requestFinal() async {
    final version = ref.read(_availProvider(widget.requestId)).valueOrNull;
    if (version == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .requestVerification(version.id);
      if (mounted) setState(() => _requested = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(_availProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('التوفر والجدوى')),
      body: quote.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل التفاصيل',
          onRetry: () => ref.invalidate(_availProvider(widget.requestId)),
        ),
        data: (v) {
          if (v == null) {
            return const AppEmptyState(title: 'مفيش عرض سعر لسه');
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Text(
                'التوفر والجدوى حالة كل بند على حدة. طلب التأكد النهائي '
                'مش بيحجز الخامة ومش بيعقد.',
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpacing.x4),
              for (final item in v.items)
                _ItemCard(item: item),
              const SizedBox(height: AppSpacing.x6),
              if (_requested)
                AppCard(
                  color: AppColors.sage100,
                  child: Text(
                    'طلب التأكد النهائي اتسجل، هيوصلك الرد هنا',
                    style: AppText.bodyMedium
                        .copyWith(color: AppColors.sage700),
                  ),
                )
              else
                AppButton(
                  label: 'طلب التأكد النهائي',
                  isLoading: _busy,
                  onPressed: v.status == 'sent' ? _requestFinal : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});

  final QuoteItem item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: AppText.bodyMedium),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              Expanded(
                child: _CheckBlock(
                  title: 'التوفر',
                  status: item.availabilityStatus,
                  reason: item.availabilityReason,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: _CheckBlock(
                  title: 'الجدوى',
                  status: item.feasibilityStatus,
                  reason: item.feasibilityReason,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckBlock extends StatelessWidget {
  const _CheckBlock({
    required this.title,
    required this.status,
    required this.reason,
  });

  final String title;
  final String? status;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'available_in_catalog' || 'available_in_stock' ||
      'available_from_supplier' ||
      'feasible' => ('متاح / ممكن', AppColors.sage700),
      'pending_verification' || 'pending_approval' ||
      'requires_technical_review' => ('قيد المراجعة', AppColors.orangeChipText),
      'feasible_with_conditions' => ('بشروط', AppColors.sage600),
      'alternative_suggested' => ('بديل', AppColors.infoChipText),
      'requires_design_modification' => ('محتاج تعديل', AppColors.infoChipText),
      'unavailable' || 'discontinued' ||
      'not_feasible_current_capabilities' => ('مش متاح', AppColors.clay700),
      _ => ('-', AppColors.textBrown),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.tiny),
        Text(label, style: AppText.caption.copyWith(color: color)),
        if (reason != null && reason!.isNotEmpty)
          Text(reason!, style: AppText.tiny, maxLines: 3),
      ],
    );
  }
}
