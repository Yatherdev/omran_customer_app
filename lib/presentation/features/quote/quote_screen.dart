import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _quoteProvider = FutureProvider.family<QuoteVersion?, String>(
  (ref, requestId) async {
    final q = await ref
        .watch(quoteRepositoryProvider)
        .fetchQuoteForRequest(requestId);
    return q?.version;
  },
);

String _money(num v) => '${NumberFormat('#,##0', 'en').format(v)} ج.م';

String _kindLabel(String kind) => switch (kind) {
      'material' => 'خامة',
      'accessory' => 'إكسسوار',
      'finish' => 'تشطيب',
      'transport' => 'نقل',
      'installation' => 'تركيب',
      _ => 'أخرى',
    };

/// C7 Quote [p28]: version, validity, itemized lines, terms, actions.
/// C8 availability/feasibility chips are shown per item; the full
/// verification screen is one tap away.
class QuoteScreen extends ConsumerStatefulWidget {
  const QuoteScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<QuoteScreen> createState() => _QuoteScreenState();
}

class _QuoteScreenState extends ConsumerState<QuoteScreen> {
  bool _busy = false;

  Future<void> _respond(String action) async {
    final version = ref.read(_quoteProvider(widget.requestId)).valueOrNull;
    if (version == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(version.id, action);
      ref.invalidate(_quoteProvider(widget.requestId));
      if (action == 'accept' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم قبول العرض')),
        );
      }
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

  Future<void> _askChange() async {
    // Opens the request conversation; the expert sees the quote card there.
    try {
      final convId = await ref
          .read(chatRepositoryProvider)
          .openRequestChat(widget.requestId);
      if (mounted) context.push('/chat/$convId');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(_quoteProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('عرض السعر')),
      body: quote.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل العرض',
          onRetry: () => ref.invalidate(_quoteProvider(widget.requestId)),
        ),
        data: (v) {
          if (v == null) {
            return const AppEmptyState(
              title: 'مفيش عرض سعر لسه',
              message: 'أول ما الخبير يجهز العرض هيظهر هنا',
            );
          }
          final open = v.status == 'sent' && v.customerResponse == null;
          final expired = v.status == 'expired';
          final accepted = v.status == 'accepted';

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x2,
                      vertical: AppSpacing.x1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.oak200,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('إصدار ${v.versionNo}',
                        style: AppText.caption),
                  ),
                  const Spacer(),
                  if (v.validUntil != null)
                    Text(
                      'صالح حتى ${v.validUntil}',
                      style: AppText.caption,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.x3),
              Text(_money(v.total), style: AppText.display),
              if (v.transport > 0 || v.installation > 0)
                Text(
                  'شامل النقل ${_money(v.transport)} والتركيب ${_money(v.installation)}',
                  style: AppText.caption,
                ),
              if (expired)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.x2),
                  child: Text(
                    'انتهت صلاحية العرض، اطلب من الخبير تجديده',
                    style: AppText.caption.copyWith(color: AppColors.clay700),
                  ),
                ),
              const SizedBox(height: AppSpacing.x4),
              Text('البنود', style: AppText.section),
              const SizedBox(height: AppSpacing.x2),
              for (final item in v.items)
                _QuoteItemRow(item: item),
              const SizedBox(height: AppSpacing.x4),
              if (v.paymentTerms != null) ...[
                Text('شروط الدفع', style: AppText.section),
                const SizedBox(height: AppSpacing.x1),
                Text(v.paymentTerms!, style: AppText.bodyMedium),
                const SizedBox(height: AppSpacing.x3),
              ],
              if (v.warrantyTerms != null) ...[
                Text('الضمان', style: AppText.section),
                const SizedBox(height: AppSpacing.x1),
                Text(v.warrantyTerms!, style: AppText.bodyMedium),
                const SizedBox(height: AppSpacing.x3),
              ],
              const SizedBox(height: AppSpacing.x2),
              AppButton(
                label: 'التفاصيل والتوفر',
                style: AppButtonStyle.outline,
                onPressed: () => context.push(
                  '/request/${widget.requestId}/quote/availability',
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              if (open) ...[
                AppButton(
                  label: 'قبول العرض',
                  isLoading: _busy,
                  onPressed: () => _respond('accept'),
                ),
                const SizedBox(height: AppSpacing.x2),
                AppButton(
                  label: 'اطلب تعديل',
                  style: AppButtonStyle.outline,
                  onPressed: _busy ? null : _askChange,
                ),
              ] else if (accepted) ...[
                AppCard(
                  color: AppColors.sage100,
                  child: Text(
                    'تم قبول العرض، جاري تجهيز العقد',
                    style: AppText.bodyMedium
                        .copyWith(color: AppColors.sage700),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _QuoteItemRow extends StatelessWidget {
  const _QuoteItemRow({required this.item});

  final QuoteItem item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_kindLabel(item.kind)} · ${item.title}',
                  style: AppText.bodyMedium,
                ),
              ),
              Text(_money(item.lineTotal), style: AppText.bodyMedium),
            ],
          ),
          if (item.unitPrice > 0)
            Text(
              '${_money(item.unitPrice)} × ${item.qty}${item.unit ?? ''}',
              style: AppText.tiny,
            ),
          if (item.availabilityStatus != null ||
              item.feasibilityStatus != null) ...[
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x1,
              children: [
                if (item.availabilityStatus != null)
                  _StatusChip(
                    label: _availabilityLabel(item.availabilityStatus!),
                    color: _availabilityColor(item.availabilityStatus!),
                  ),
                if (item.feasibilityStatus != null)
                  _StatusChip(
                    label: _feasibilityLabel(item.feasibilityStatus!),
                    color: _feasibilityColor(item.feasibilityStatus!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: AppText.tiny.copyWith(color: color)),
    );
  }
}

String _availabilityLabel(String v) => switch (v) {
      'available_in_catalog' => 'متاح في الكتالوج',
      'available_in_stock' => 'متاح في المخزن',
      'available_from_supplier' => 'متاح من المورد',
      'pending_verification' => 'قيد التحقق',
      'unavailable' => 'غير متاح',
      'discontinued' => 'متوقف',
      'alternative_suggested' => 'بديل مقترح',
      _ => v,
    };

Color _availabilityColor(String v) => switch (v) {
      'available_in_catalog' || 'available_in_stock' ||
      'available_from_supplier' =>
        AppColors.sage700,
      'pending_verification' => AppColors.orangeChipText,
      'alternative_suggested' => AppColors.infoChipText,
      _ => AppColors.clay700,
    };

String _feasibilityLabel(String v) => switch (v) {
      'feasible' => 'قابل للتنفيذ',
      'feasible_with_conditions' => 'قابل بشروط',
      'requires_technical_review' => 'محتاج مراجعة فنية',
      'requires_design_modification' => 'محتاج تعديل تصميم',
      'not_feasible_current_capabilities' => 'غير قابل حالياً',
      'pending_approval' => 'مستني موافقة',
      _ => v,
    };

Color _feasibilityColor(String v) => switch (v) {
      'feasible' => AppColors.sage700,
      'feasible_with_conditions' => AppColors.sage600,
      'pending_approval' || 'requires_technical_review' =>
        AppColors.orangeChipText,
      'requires_design_modification' => AppColors.infoChipText,
      _ => AppColors.clay700,
    };
