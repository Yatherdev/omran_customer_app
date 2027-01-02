// الإيصالات: كل الدفعات المدفوعة اللي عليها إيصال، وكل كارت بيفتح إيصاله.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/payment_names.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../data/finance_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../core/app_failure.dart';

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
        title: Text(AppLocalizations.of(context).receipts),
        centerTitle: true,
      ),
      body: AppRefresh(
        onRefresh: () => refreshAll(ref, [financeProvider]),
        child: async.when(
          loading: () => const AppLoadingBar(),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_receipts'),
            title: AppLocalizations.of(context).receiptsLoadError,
            onRetry: () => ref.invalidate(financeProvider),
          ),
          data: (snapshot) {
            final receipts = snapshot.recentPayments
                .where((p) => p.hasReceipt)
                .toList(growable: false);
            if (receipts.isEmpty) {
              return ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
                children: const [_EmptyReceipts()],
              );
            }
            return ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 28),
              children: [
                _Summary(
                  total: receipts.fold<double>(0, (a, b) => a + b.amountEgp),
                  count: receipts.length,
                ),
                const SizedBox(height: AppSpace.s14),
                for (var i = 0; i < receipts.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpace.s10),
                  _ReceiptCard(row: receipts[i]),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// ملخص فوق القائمة: إجمالي المدفوع وعدد الإيصالات.
class _Summary extends StatelessWidget {
  const _Summary({required this.total, required this.count});

  final double total;
  final int count;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final s = Sizes.of(context);
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: s.d(AppSpace.glassPadH),
        vertical: s.d(AppSpace.glassRowPadV),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).totalPaid,
            textAlign: TextAlign.start,
            style: text.caption.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            AppFormats.of(AppLocalizations.of(context).localeName).egp(total),
            textAlign: TextAlign.start,
            style: text.pageTitle.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            '${AppFormats.of(AppLocalizations.of(context).localeName).digits(count)} '
            '${count == 1 ? AppLocalizations.of(context).receiptsCountOne : AppLocalizations.of(context).receiptsCountMany}',
            textAlign: TextAlign.start,
            style: text.caption.copyWith(color: AppColors.muted),
          ),
        ],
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
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/payment/${row.paymentId}/receipt'),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paymentKindTitleFor(
                        row.kind,
                        isArabic: AppFormats.of(
                          AppLocalizations.of(context).localeName,
                        ).isArabic,
                      ),
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      AppFormats.of(
                        AppLocalizations.of(context).localeName,
                      ).date(row.paidAt),
                      style: text.caption.copyWith(color: AppColors.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Text(
                AppFormats.of(
                  AppLocalizations.of(context).localeName,
                ).egp(row.amountEgp),
                style: text.cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(width: AppSpace.s10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s3),
                decoration: BoxDecoration(
                  color: AppColors.deepSuccess.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.row),
                ),
                child: Text(
                  AppLocalizations.of(context).statePaid,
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
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Text(
        AppLocalizations.of(context).receiptsEmpty,
        textAlign: TextAlign.center,
        style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
      ),
    );
  }
}
