// عرض جديد بدل اللي قبله.
// قبل كده التطبيق كان بيقرا النسخة الحالية بس، فمفيش حاجة بتقول للعميل
// إن فيه نسخة جديدة ولا إيه اللي اتغير. السجل هنا جاي من get_quote_history.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'quote_document.dart';
import 'quote_palette.dart';
import 'quote_shared.dart';

/// صف واحد من سجل العروض — نفس اللي get_quote_history بيرجعه.
class QuoteHistoryRow {
  const QuoteHistoryRow({
    required this.versionId,
    required this.offerNumber,
    required this.roomName,
    required this.versionNo,
    required this.status,
    required this.issuedAt,
    required this.validUntil,
    required this.total,
    required this.isCurrent,
    required this.cancelledReason,
  });

  final String versionId;
  final String offerNumber;
  final String roomName;
  final int versionNo;
  final String status;
  final DateTime? issuedAt;
  final String? validUntil;
  final double total;
  final bool isCurrent;
  final String? cancelledReason;

  factory QuoteHistoryRow.fromJson(Map<String, dynamic> j) => QuoteHistoryRow(
        versionId: j['version_id'] as String? ?? '',
        offerNumber: j['offer_number'] as String? ?? '',
        roomName: (j['room_name'] as String? ?? '').trim(),
        versionNo: (j['version_no'] as num?)?.toInt() ?? 1,
        status: j['status'] as String? ?? '',
        issuedAt: DateTime.tryParse(j['issued_at']?.toString() ?? ''),
        validUntil: j['valid_until']?.toString(),
        total: (j['total'] as num?)?.toDouble() ?? 0,
        isCurrent: j['is_current'] == true,
        cancelledReason: (j['cancelled_reason'] as String?)?.trim(),
      );

  bool get isAccepted => status == 'accepted';

  bool get isClosed =>
      status == 'superseded' ||
      status == 'rejected' ||
      status == 'cancelled' ||
      status == 'expired';

  String get statusAr => switch (status) {
        'accepted' => 'معتمد',
        'superseded' => 'اتقفلت',
        'rejected' => 'مرفوض',
        'cancelled' => 'ملغي',
        'expired' => 'انتهت',
        _ => 'مفتوح',
      };
}

final quoteHistoryProvider =
    FutureProvider.family<List<QuoteHistoryRow>, String>((ref, requestId) async {
  final rows = await Supabase.instance.client
      .rpc<dynamic>('get_quote_history', params: {'p_request_id': requestId});
  return [
    for (final r in (rows as List? ?? const []))
      QuoteHistoryRow.fromJson(Map<String, dynamic>.from(r as Map)),
  ];
});

class QuoteNewVersionScreen extends ConsumerWidget {
  const QuoteNewVersionScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteHistoryProvider(requestId));
    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        foregroundColor: Q.ink,
        title: const Text(
          'عرض السعر',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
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
              const Text(
                'عرض جديد\nبدل اللي قبله',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 23,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: Q.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'فريق عمران عدّل العرض بعد طلبك. النسخة القديمة اتقفلت، '
                'ودي النسخة الجديدة. البنود الكاملة في العرض نفسه.',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 11.5,
                  height: 1.8,
                  color: Q.label,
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
              const Text(
                'اللي اتغير',
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Q.label,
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
                        style: const TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 10.5,
                          height: 1.7,
                          color: Q.quiet,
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
            color: Q.page,
            border: Border(top: BorderSide(color: Q.barLine)),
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
              : const Border(bottom: BorderSide(color: Q.rowLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: current ? Q.primary : Q.tile,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: current ? Q.primary : Q.btnLine),
              ),
              child: Center(
                child: Text(
                  quoteNumAr(row.versionNo),
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: current ? Q.btnText : Q.quiet,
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
                        style: const TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Q.ink,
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
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 9.5,
                      color: Q.quiet,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              quoteMoneyAr(row.total),
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: current ? Q.ink : Q.quiet,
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
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 11.5,
                color: Q.label,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            change.from,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 11.5,
              color: Q.quiet,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.arrow_back, size: 12, color: Q.quiet),
          ),
          Text(
            change.to,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Q.ink,
            ),
          ),
        ],
      ),
    );
  }
}
