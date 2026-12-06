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

final _contractProvider = FutureProvider.family<
    ({Contract? contract, QuoteVersion? version}), String>(
  (ref, requestId) async {
    final repo = ref.watch(quoteRepositoryProvider);
    final contract = await repo.fetchContractForRequest(requestId);
    QuoteVersion? version;
    if (contract != null) {
      final q = await repo.fetchQuoteForRequest(requestId);
      if (q != null && q.version.id == contract.quoteVersionId) {
        version = q.version;
      }
    }
    return (contract: contract, version: version);
  },
);

/// C12 Contract [p33]: summary + approve. FLAG_SECURE on the PDF viewer
/// comes with the document step; approval calls contract_approve.
class ContractScreen extends ConsumerStatefulWidget {
  const ContractScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends ConsumerState<ContractScreen> {
  bool _busy = false;

  Future<void> _approve() async {
    final data = ref.read(_contractProvider(widget.requestId)).valueOrNull;
    if (data == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد العقد؟'),
        content: const Text(
          'بعد الموافقة العقد بيتقفل ومفيش تعديلات إلا بطلب تعديل رسمي',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('وافق'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .approveContract(data.contract!.id);
      ref.invalidate(_contractProvider(widget.requestId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم توقيع العقد')),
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

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_contractProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('العقد')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل العقد',
          onRetry: () =>
              ref.invalidate(_contractProvider(widget.requestId)),
        ),
        data: (d) {
          final c = d.contract;
          if (c == null) {
            return const AppEmptyState(
              title: 'مفيش عقد لسه',
              message: 'أول ما يتقبل عرض السعر ويتجهز العقد هيظهر هنا',
            );
          }
          final v = d.version;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('ملخص العقد', style: AppText.section),
                        ),
                        Text(
                          switch (c.status) {
                            'sent' => 'مستني موافقتك',
                            'approved_electronically' => 'موقع إلكترونياً',
                            'signed_in_person' => 'موقع حضورياً',
                            'cancelled' => 'ملغي',
                            _ => c.status,
                          },
                          style: AppText.caption.copyWith(
                            color: c.frozen
                                ? AppColors.sage700
                                : AppColors.orangeChipText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x3),
                    if (v != null) ...[
                      _row('الإجمالي', '${v.total} ج.م'),
                      if (v.paymentTerms != null)
                        _row('الدفع', v.paymentTerms!),
                      if (v.warrantyTerms != null)
                        _row('الضمان', v.warrantyTerms!),
                    ],
                    if (c.frozen)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.x2),
                        child: Text(
                          'العقد مقفول. أي تغيير بيتم بطلب تعديل رسمي',
                          style: AppText.caption
                              .copyWith(color: AppColors.sage700),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              if (c.status == 'sent') ...[
                AppButton(
                  label: 'موافقة على العقد',
                  isLoading: _busy,
                  onPressed: _approve,
                ),
                const SizedBox(height: AppSpacing.x2),
                AppButton(
                  label: 'سأوقع حضورياً',
                  style: AppButtonStyle.outline,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.x2),
                Center(
                  child: TextButton(
                    onPressed: () {},
                    child: const Text('عرض العقد كامل (PDF)'),
                  ),
                ),
              ] else if (c.frozen) ...[
                AppCard(
                  color: AppColors.sage100,
                  child: Text(
                    'العقد موقع وشغال. صور التنفيذ هتظهر في صفحة المتابعة',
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

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 80,
              child: Text(k, style: AppText.caption),
            ),
            Expanded(child: Text(v, style: AppText.bodyMedium)),
          ],
        ),
      );
}
