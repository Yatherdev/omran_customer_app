import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/execution_repository.dart';
import '../../../data/models.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _paymentsProvider = FutureProvider.family<List<Payment>, String>(
  (ref, requestId) =>
      ref.watch(executionRepositoryProvider).fetchPayments(requestId),
);

String paymentStatusLabel(String s) => switch (s) {
      'paid' => 'مدفوعة',
      'due' => 'مستحقة',
      'overdue' => 'متأخرة',
      _ => 'قادمة',
};

/// C13 الدفعات [p34]: paid total + progress, schedule list, receipt note.
/// No card data anywhere - payment happens outside the app.
class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_paymentsProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('الدفعات')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الدفعات',
          onRetry: () => ref.invalidate(_paymentsProvider(requestId)),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              title: 'مفيش دفعات لسه',
              message: 'جدول الدفع هيظهر هنا بعد التعاقد',
            );
          }
          final total = items.fold<double>(0, (a, p) => a + p.amount);
          final paid = items
              .where((p) => p.status == 'paid')
              .fold<double>(0, (a, p) => a + p.amount);
          final progress = total == 0 ? 0.0 : paid / total;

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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('المدفوع', style: AppText.caption),
                              Text(
                                '${_money(paid)} من ${_money(total)} ج.م',
                                style: AppText.section,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: AppText.title
                              .copyWith(color: AppColors.sage700),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.oak200,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.sage600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              for (var i = 0; i < items.length; i++) ...[
                _PaymentRow(payment: items[i], index: i + 1),
                const SizedBox(height: AppSpacing.x3),
              ],
              const SizedBox(height: AppSpacing.x2),
              Text(
                'الدفع بيتم في الورشة أو عبر بوابة الدفع لما تتوفر. مفيش بيانات كروت بتتخزن في التطبيق.',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x6),
            ],
          );
        },
      ),
    );
  }

  static String _money(double v) => NumberFormat('#,##0', 'en').format(v);
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.index});

  final Payment payment;
  final int index;

  @override
  Widget build(BuildContext context) {
    final paid = payment.status == 'paid';
    final color = paid
        ? AppColors.sage700
        : payment.status == 'overdue'
            ? AppColors.clay700
            : AppColors.textBrown;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              paid ? Icons.check : Icons.payments_outlined,
              size: 20,
              color: color,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$index. ${payment.label}', style: AppText.bodyMedium),
                Text(
                  [
                    if (payment.dueDate != null)
                      DateFormat('d MMM y', 'ar')
                          .format(DateTime.parse(payment.dueDate!)),
                    if (paid && payment.paidAt != null)
                      'اتدفعت ${DateFormat('d MMM', 'ar').format(DateTime.parse(payment.paidAt!))}',
                  ].join(' · '),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${NumberFormat('#,##0', 'en').format(payment.amount)} ج.م',
                style: AppText.bodyMedium,
              ),
              Text(
                paymentStatusLabel(payment.status),
                style: AppText.tiny.copyWith(color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
