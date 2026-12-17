// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/payment_repository.dart';
import '../quote_doc/quote_document.dart';
import '../quote_doc/quote_palette.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';

class PaymentDueScreen extends ConsumerWidget {
  const PaymentDueScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderPaymentsProvider(requestId));
    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        foregroundColor: Q.ink,
        title: Text(
          'الدفعات',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: Q.primary),
        ),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(orderPaymentsProvider(requestId)),
            child: const Text('حصلت مشكلة، جرّب تاني'),
          ),
        ),
        data: (rows) => _body(context, ref, rows),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, List<OrderPaymentRow> rows) {
    final due = rows.where((r) => r.dueNow).toList();
    final next = due.isEmpty ? null : due.first;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        if (next != null) ...[
          Text(
            'مستحقة عليك دلوقتي',
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(10.5),
              fontWeight: FontWeight.w700,
              color: Q.gold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            next.titleAr,
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(23),
              fontWeight: FontWeight.w700,
              color: Q.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${next.subtitleAr} · ${quotePercentAr(next.percent)} من إجمالي العرض',
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: context.sizes.f(11.5),
              height: 1.7,
              color: Q.label,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Q.sheet,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Q.sheetBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المطلوب',
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: context.sizes.f(10),
                    color: Q.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatEgp(next.amountEgp),
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: context.sizes.f(27),
                    fontWeight: FontWeight.w700,
                    color: Q.primary,
                  ),
                ),
                const SizedBox(height: 12),
                _PrimaryAction(
                  label: 'ارفع إثبات الدفع',
                  onTap: () => context.push(
                    '/pay/$requestId/proof?payment=${next.id}',
                  ),
                ),
                // الزيارة شغالة على الدفعة الأولى بس (شاشة الزيارة بتحجز
                // ميعاد للعميل وبتأكد المقدم)، فمابنعرضهاش لدفعة التصنيع
                // أو التسليم.
                if (next.kind == 'deposit') ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => context.push('/visit/$requestId'),
                    child: const Text('أو ادفع كاش في الورشة'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          'كل الدفعات',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: context.sizes.f(10.5),
            fontWeight: FontWeight.w700,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 8),
        for (final row in rows) ...[
          _PaymentTile(
            row: row,
            onUpload: row.state == 'due' || row.state == 'rejected'
                ? () => context.push(
                      '/pay/$requestId/proof?payment=${row.id}',
                    )
                : null,
          ),
          const SizedBox(height: 10),
        ],
        if (rows.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text(
              'لسه مفيش دفعات على الطلب ده.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(11.5),
                color: Q.quiet,
              ),
            ),
          ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: Material(
        color: Q.primary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: context.sizes.f(14),
                fontWeight: FontWeight.w700,
                color: Q.btnText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.row, this.onUpload});

  final OrderPaymentRow row;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (row.state) {
      'paid' => (Q.okBg, Q.ok),
      'rejected' => (Q.failBg, Q.fail),
      'under_review' => (Q.warnBg, Q.warnFg),
      _ => (Q.tile, Q.label),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Q.sheet,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Q.sheetBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.titleAr,
                      style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: context.sizes.f(14),
                        fontWeight: FontWeight.w700,
                        color: Q.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${row.subtitleAr} · ${quotePercentAr(row.percent)}',
                      style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: context.sizes.f(10),
                        color: Q.quiet,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  row.stateAr,
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: context.sizes.f(9.5),
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                formatEgp(row.amountEgp),
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(15),
                  fontWeight: FontWeight.w700,
                  color: Q.primary,
                ),
              ),
              const Spacer(),
              if (onUpload != null)
                TextButton(
                  onPressed: onUpload,
                  child: Text(
                    row.state == 'rejected' ? 'ارفع تاني' : 'ارفع الإثبات',
                  ),
                ),
            ],
          ),
          if (row.state == 'rejected' &&
              (row.rejectReason ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Q.failBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'الورشة رفضت الإثبات: ${row.rejectReason}',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: context.sizes.f(10.5),
                  height: 1.6,
                  color: Q.fail,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
