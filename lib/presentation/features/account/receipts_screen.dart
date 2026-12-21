// الإيصالات: كل الدفعات المدفوعة اللي عليها إيصال، وكل كارت بيفتح إيصاله.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../data/finance_repository.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/omran_back_button.dart';

class ReceiptsScreen extends ConsumerWidget {
  const ReceiptsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeProvider);
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 56,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: const Text('الإيصالات'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
        ),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الإيصالات',
          onRetry: () => ref.invalidate(financeProvider),
        ),
        data: (snapshot) {
          final receipts = snapshot.recentPayments
              .where((p) => p.hasReceipt)
              .toList(growable: false);
          if (receipts.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: const [_EmptyReceipts()],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            itemCount: receipts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ReceiptCard(row: receipts[i]),
          );
        },
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.row});

  final FinancePaymentRow row;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/payment/${row.paymentId}/receipt'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.titleAr,
                    style: text.cardTitle.copyWith(color: AppColors.heading),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDateAr(row.paidAt),
                    style: text.caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                formatEgp(row.amountEgp),
                style: text.cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.deepSuccess.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'مدفوعة',
                  style: text.caption.copyWith(color: AppColors.deepSuccess),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مفيش إيصالات لسه: بلوك بإطار متقطع زي باقي الشاشات.
class _EmptyReceipts extends StatelessWidget {
  const _EmptyReceipts();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Text(
        'لسه مفيش إيصالات — أول دفعة تتعتمد هيظهر إيصالها هنا.',
        textAlign: TextAlign.center,
        style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
      ),
    );
  }
}
