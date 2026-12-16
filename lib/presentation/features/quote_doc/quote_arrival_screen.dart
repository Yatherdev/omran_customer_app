// وصل عرض سعر جديد — الشاشة اللي بتفتح من إشعار «عرض السعر جاهز».
// قبل كده الإشعار كان بيفتح الطلب، والعميل كان لازم يدور على العرض بنفسه.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_palette.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';

class QuoteArrivalScreen extends ConsumerStatefulWidget {
  const QuoteArrivalScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<QuoteArrivalScreen> createState() => _QuoteArrivalScreenState();
}

class _QuoteArrivalScreenState extends ConsumerState<QuoteArrivalScreen> {
  String? _versionId;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final quote = await ref
          .read(quoteRepositoryProvider)
          .fetchQuoteForRequest(widget.requestId);
      final id = quote?.version.id;
      if (!mounted) return;
      setState(() {
        _versionId = id;
        _loading = false;
        _failed = id == null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final versionId = _versionId;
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
      body: _loading
          ? const QuoteLoading()
          : versionId == null
              ? QuoteErrorView(onRetry: _resolve)
              : _body(versionId),
    );
  }

  Widget _body(String versionId) {
    final async = ref.watch(quoteViewProvider(versionId));
    return async.when(
      loading: () => const QuoteLoading(),
      error: (_, __) => QuoteErrorView(
        onRetry: () => ref.invalidate(quoteViewProvider(versionId)),
      ),
      data: (data) {
        final d = data.doc;
        final expired = d.isExpired;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  const Text(
                    'عرض سعر جديد',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 10.5,
                      letterSpacing: 1.1,
                      color: Q.label,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'عرضك جاهز للمراجعة',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 23,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: Q.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'فريق عمران راجع طلبك وحسب السعر. بص على البنود '
                    'والمواصفات، ولو كل حاجة تمام أكده عشان نبدأ التنفيذ.',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11.5,
                      height: 1.75,
                      color: Q.label,
                    ),
                  ),
                  const SizedBox(height: 14),
                  QuoteCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            expired
                                ? const QuoteChip(
                                    label: 'انتهت صلاحيته',
                                    tone: QuoteChipTone.warn,
                                    dot: true,
                                  )
                                : const QuoteChip(
                                    label: 'جاهز للمراجعة',
                                    tone: QuoteChipTone.ok,
                                    dot: true,
                                  ),
                            const Spacer(),
                            Text(
                              'عرض ${quoteOfferNoAr(d.offerNumber)}',
                              style: const TextStyle(
                                fontFamily: Q.plex,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Q.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Q.rowLine,
                        ),
                        const SizedBox(height: 10),
                        QuoteRow(
                          label: 'الأوضة',
                          value: d.roomName.isEmpty ? '—' : d.roomName,
                          divider: true,
                        ),
                        QuoteRow(
                          label: 'تاريخ العرض',
                          value: quoteDateAr(d.issuedAt),
                          divider: true,
                        ),
                        QuoteRow(
                          label: 'البنود',
                          value: '${quoteNumAr(d.items.length)} بنود',
                          divider: true,
                        ),
                        QuoteRow(
                          label: 'صالح لحد',
                          value: quoteDateFromIsoAr(d.validUntil),
                          divider: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  QuoteCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QuoteAmountBlock(
                          label: 'إجمالي العرض',
                          amount: d.total,
                        ),
                        const SizedBox(height: 10),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Q.rowLine,
                        ),
                        const SizedBox(height: 4),
                        QuoteRow(
                          label:
                              'المقدم ${quotePercentAr(d.depositPercent)} عند التأكيد',
                          value: quoteMoneyAr(d.depositEgp),
                          divider: true,
                        ),
                        QuoteRow(
                          label: 'الباقي عند التسليم',
                          value: quoteMoneyAr(d.balanceEgp),
                          divider: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  QuoteCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'تقدر تعمل إيه هنا',
                          style: TextStyle(
                            fontFamily: Q.plex,
                            fontSize: 10.5,
                            color: Q.label,
                          ),
                        ),
                        SizedBox(height: 10),
                        _ActionHint(
                          icon: Icons.receipt_long_outlined,
                          text: 'راجع البنود والمواصفات والضمان قبل ما تقرر',
                        ),
                        _ActionHint(
                          icon: Icons.edit_outlined,
                          text: 'اطلب تعديل على السعر أو الخامة قبل التأكيد',
                        ),
                        _ActionHint(
                          icon: Icons.check_circle_outline,
                          text: 'أكد العرض وادفع المقدم عشان نبدأ',
                          last: true,
                        ),
                      ],
                    ),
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
                      label: expired ? 'شوف العرض' : 'افتح عرض السعر',
                      onTap: () => context.pushReplacement(
                        expired
                            ? '/quote/$versionId/expired'
                            : '/quote/$versionId',
                      ),
                    ),
                    const SizedBox(height: 2),
                    QuoteGhostButton(
                      label: 'بعدين',
                      onTap: () => context.pop(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActionHint extends StatelessWidget {
  const _ActionHint({
    required this.icon,
    required this.text,
    this.last = false,
  });

  final IconData icon;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Q.copper),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 11.5,
                height: 1.6,
                color: Q.money,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
