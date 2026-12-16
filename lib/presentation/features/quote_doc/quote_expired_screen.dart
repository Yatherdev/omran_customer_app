// العرض انتهت صلاحيته.
// قبل كده الشاشة كانت بتقول «انتهت صلاحية العرض. اطلب عرض جديد» في سطر
// جوه لوحة الأزرار، والزرار نفسه مقفول: مفيش حاجة العميل يعملها.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_palette.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';

class QuoteExpiredScreen extends ConsumerStatefulWidget {
  const QuoteExpiredScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteExpiredScreen> createState() => _QuoteExpiredScreenState();
}

class _QuoteExpiredScreenState extends ConsumerState<QuoteExpiredScreen> {
  bool _busy = false;

  Future<void> _askForNewQuote(QuoteViewData data) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(widget.versionId, 'ask_change');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('وصل طلبك للورشة. هيبعتولك عرض محدّث بنفس البنود.'),
        ),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الطلب مانفعش، جرّب تاني.')),
      );
    }
  }

  /// «كلّم الفريق» بيفتح شات الطلب لو موجود، وإلا بيرجع للطلب نفسه.
  Future<void> _openChat(QuoteViewData data) async {
    final requestId = data.snapshot.requestId;
    try {
      final conversations =
          await ref.read(chatRepositoryProvider).fetchConversations();
      final forRequest = conversations
          .where((Conversation c) => c.requestId == requestId)
          .toList();
      if (!mounted) return;
      if (forRequest.isNotEmpty) {
        context.push('/chat/${forRequest.first.id}');
      } else {
        context.push('/request/$requestId');
      }
    } catch (_) {
      if (mounted) context.push('/request/$requestId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quoteViewProvider(widget.versionId));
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
          onRetry: () => ref.invalidate(quoteViewProvider(widget.versionId)),
        ),
        data: (data) => _body(data),
      ),
    );
  }

  Widget _body(QuoteViewData data) {
    final d = data.doc;
    final validUntil = quoteDateFromIsoAr(d.validUntil);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF7EDDA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.schedule,
                    size: 24,
                    color: Color(0xFF8A5A12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'العرض ده انتهى',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: Q.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'العرض كان صالح لحد $validUntil. بعد المدة دي الأسعار بتتغير '
                'مع أسعار الخامات، فمش بنقدر نأكده زي ما هو.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 11.5,
                  height: 1.8,
                  color: Q.label,
                ),
              ),
              const SizedBox(height: 16),
              QuoteCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const QuoteChip(
                          label: 'انتهت صلاحيته',
                          tone: QuoteChipTone.warn,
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
                    const Divider(height: 1, thickness: 1, color: Q.rowLine),
                    const SizedBox(height: 10),
                    QuoteRow(
                      label: 'صدر في',
                      value: quoteDateAr(d.issuedAt),
                      divider: true,
                    ),
                    QuoteRow(
                      label: 'كان صالح لحد',
                      value: validUntil,
                      divider: true,
                    ),
                    QuoteRow(
                      label: 'الإجمالي وقت الإصدار',
                      value: quoteMoneyAr(d.total),
                      valueColor: Q.quiet,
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
                    const Text(
                      'تقدر تعمل إيه',
                      style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 10.5,
                        color: Q.label,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'اطلب عرض محدّث، هيراجعوا الأسعار وهيبعتلك نفس البنود '
                      'بسعر اليوم في عرض جديد.',
                      style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11.5,
                        height: 1.8,
                        color: Q.money,
                      ),
                    ),
                    const SizedBox(height: 12),
                    QuotePrimaryButton(
                      label: 'اطلب عرض محدّث',
                      busy: _busy,
                      onTap: () => _askForNewQuote(data),
                    ),
                    const SizedBox(height: 2),
                    QuoteGhostButton(
                      label: 'كلّم الفريق',
                      onTap: () => _openChat(data),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'طلبك نفسه لسه موجود، مفيش حاجة اتلغت.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 10.5,
                  color: Q.quiet,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
