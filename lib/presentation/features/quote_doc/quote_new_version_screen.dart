// عرض جديد بدل اللي قبله.
// قبل كده التطبيق كان بيقرا النسخة الحالية بس، فمفيش حاجة بتقول للعميل
// إن فيه نسخة جديدة ولا إيه اللي اتغير. السجل هنا جاي من get_quote_history.
import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../core/theme/theme.dart';

class QuoteNewVersionScreen extends ConsumerWidget {
  const QuoteNewVersionScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteHistoryProvider(requestId));
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: const Text('عرض السعر'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const QuoteLoading(),
        error: (_, __) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteHistoryProvider(requestId)),
        ),
        data: (rows) => rows.isEmpty
            ? const QuoteErrorView(onRetry: _noop)
            : _body(context, rows),
      ),
    );
  }

  static void _noop() {}

  Widget _body(BuildContext context, List<QuoteHistoryRow> rows) {
    // السجل مرتب من الأحدث للأقدم في الـRPC.
    final current = rows.first;
    final previous = rows.length > 1 ? rows[1] : null;
    final changes = _changesBetween(previous, current);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              Text(
                'عرض جديد\nبدل اللي قبله',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(23),
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'فريق عمران عدّل العرض بعد طلبك. النسخة القديمة اتقفلت، '
                'ودي النسخة الجديدة. البنود الكاملة في العرض نفسه.',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11.5),
                  height: 1.8,
                  color: AppColors.quietText,
                ),
              ),
              const SizedBox(height: 16),
              QuoteCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      _VersionRow(
                        row: rows[i],
                        current: i == 0,
                        last: i == rows.length - 1,
                        onTap: () => context.push('/quote/${rows[i].versionId}'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'اللي اتغير',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(10.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.quietText,
                ),
              ),
              const SizedBox(height: 8),
              QuoteCard(
                child: Column(
                  children: [
                    for (var i = 0; i < changes.length; i++)
                      _ChangeRow(change: changes[i], first: i == 0),
                    if (current.cancelledReason != null &&
                        current.cancelledReason!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        current.cancelledReason!,
                        style: TextStyle(
                          fontFamily: AppText.sans,
                          fontSize: context.sizes.f(10.5),
                          height: 1.7,
                          color: AppColors.quieterText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              QuoteNoteBar(
                text: 'النسخة الجديدة صالحة لحد '
                    '${quoteDateFromIsoAr(current.validUntil)}.',
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QuotePrimaryButton(
                  label: 'افتح العرض الجديد',
                  onTap: () => context.pushReplacement(
                    '/quote/${current.versionId}',
                  ),
                ),
                const SizedBox(height: 2),
                if (previous != null)
                  QuoteGhostButton(
                    label: 'شوف العرض القديم',
                    onTap: () => context.push('/quote/${previous.versionId}'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// الفروق بين النسختين من بيانات السجل نفسها: الإجمالي، الصلاحية، الحالة.
  /// مفيش مقارنة بند بند، لأن get_quote_history مش بيرجع بنود النسخ القديمة.
  List<({String label, String from, String to})> _changesBetween(
    QuoteHistoryRow? previous,
    QuoteHistoryRow current,
  ) {
    final rows = <({String label, String from, String to})>[];
    if (previous != null) {
      if (previous.total != current.total) {
        rows.add((
          label: 'الإجمالي',
          from: quoteMoneyAr(previous.total),
          to: quoteMoneyAr(current.total),
        ));
      }
      if (previous.validUntil != current.validUntil) {
        rows.add((
          label: 'الصلاحية',
          from: quoteDateFromIsoAr(previous.validUntil),
          to: quoteDateFromIsoAr(current.validUntil),
        ));
      }
      if (previous.status != current.status) {
        rows.add((
          label: 'حالة النسخة القديمة',
          from: previous.statusAr,
          to: current.statusAr,
        ));
      }
    }
    if (rows.isEmpty) {
      rows.add((
        label: 'البنود',
        from: 'نفس البنود',
        to: quoteMoneyAr(current.total),
      ));
    }
    return rows;
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({
    required this.row,
    required this.current,
    required this.last,
    required this.onTap,
  });

  final QuoteHistoryRow row;
  final bool current;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.rowLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: current ? AppColors.primary : AppColors.cardTop,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: current ? AppColors.primary : AppColors.quietLine),
              ),
              child: Center(
                child: Text(
                  quoteNumAr(row.versionNo),
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(11.5),
                    fontWeight: FontWeight.w700,
                    color: current ? AppColors.onDarkSoft : AppColors.quieterText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'نسخة ${quoteNumAr(row.versionNo)}',
                        style: TextStyle(
                          fontFamily: AppText.sans,
                          fontSize: context.sizes.f(12.5),
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (current)
                        const QuoteChip(
                          label: 'جديدة',
                          tone: QuoteChipTone.ok,
                          dot: true,
                        )
                      else
                        QuoteChip(
                          label: row.statusAr,
                          tone: QuoteChipTone.muted,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (row.roomName.isNotEmpty) row.roomName,
                      quoteDateAr(row.issuedAt),
                    ].join(' · '),
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9.5),
                      color: AppColors.quieterText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              quoteMoneyAr(row.total),
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(12.5),
                fontWeight: FontWeight.w700,
                color: current ? AppColors.heading : AppColors.quieterText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change, required this.first});

  final ({String label, String from, String to}) change;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              change.label,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(11.5),
                color: AppColors.quietText,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            change.from,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(11.5),
              color: AppColors.quieterText,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            // RTL: arrow_forward بيتقلب ويشاور للشمال، يعني من «قبل» لـ«بعد».
            child:
                Icon(Icons.arrow_forward, size: 12, color: AppColors.quieterText),
          ),
          Text(
            change.to,
            style: TextStyle(
              fontFamily: AppText.sans,
              fontSize: context.sizes.f(11.5),
              fontWeight: FontWeight.w700,
              color: AppColors.heading,
            ),
          ),
        ],
      ),
    );
  }
}
