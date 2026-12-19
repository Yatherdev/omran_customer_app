// طلب تعديل على العرض.
// قبل كده مفيش أي واجهة بتستخدم quote_respond(action: ask_change) —
// العميل كان قدامه «موافق على العرض» بس.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/chat_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';
import '../../../core/theme/theme.dart';

class QuoteChangeRequestScreen extends ConsumerStatefulWidget {
  const QuoteChangeRequestScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteChangeRequestScreen> createState() =>
      _QuoteChangeRequestScreenState();
}

class _QuoteChangeRequestScreenState
    extends ConsumerState<QuoteChangeRequestScreen> {
  static const _reasons = [
    'السعر أعلى من ميزانيتي',
    'الخامة أو اللون',
    'المقاسات',
    'مدة التنفيذ',
    'حاجة تانية',
  ];

  final _details = TextEditingController();
  final _selected = <String>{};
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  String get _reasonText {
    final parts = <String>[
      if (_selected.isNotEmpty) _selected.join('، '),
      if (_details.text.trim().isNotEmpty) _details.text.trim(),
    ];
    return parts.join('\n');
  }

  Future<void> _submit(QuoteViewData data) async {
    if (_busy) return;
    final reason = _reasonText;
    if (reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('قولنا إيه اللي عايز تعدّله الأول.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(widget.versionId, 'ask_change');
      // الـRPC مش بياخد سبب، فالسبب بيتبعت كرسالة في شات الطلب لو موجود.
      await _sendReasonToChat(data.snapshot.requestId, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('وصل طلبك. هيراجعوا ويبعتولك عرض جديد بنفس البنود.'),
        ),
      );
      context.pop();
    } catch (e) {
      final failure = AppErrorReporter.instance.report(
        screen: 'quote_change_request_screen',
        operation: 'respond_quote_ask_change',
        error: e,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      );
    }
  }

  /// رفض العرض — موجود في الـRPC (reject) وكان من غير أي زرار في الواجهة.
  Future<void> _reject(QuoteViewData data) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ترفض العرض؟'),
        content: const Text(
          'لو رفضت، العرض ده بيتقفل. تقدر تطلب عرض جديد في أي وقت.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ارفض العرض'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(widget.versionId, 'reject');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اتقفل العرض. تقدر تطلب عرض جديد في أي وقت.')),
      );
      context.pop();
    } catch (e) {
      final failure = AppErrorReporter.instance.report(
        screen: 'quote_change_request_screen',
        operation: 'respond_quote_reject',
        error: e,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      );
    }
  }

  Future<void> _sendReasonToChat(String requestId, String reason) async {
    try {
      final chat = ref.read(chatRepositoryProvider);
      // محادثة الطلب نفسه — نفس المحادثة اللي العميل بيكلّم فيها الخبير.
      final conversationId = await chat.openRequestChat(requestId);
      await chat.sendMessage(
        conversationId,
        'طلب تعديل على عرض السعر:\n$reason',
      );
    } catch (e) {
      // الرسالة اختيارية — طلب التعديل نفسه اتبعت خلاص، بس بنسجل الفشل.
      AppErrorReporter.instance.report(
        screen: 'quote_change_request_screen',
        operation: 'send_change_reason',
        error: e,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quoteViewProvider(widget.versionId));
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: const Text('طلب تعديل'),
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
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              Text(
                'عايز تعدّل حاجة في العرض؟',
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
                'قولنا إيه اللي مش مناسب، وفريق عمران هيعتلك عرض معدّل. '
                'العرض الحالي هيفضل شغال لحد ما توصل النسخة الجديدة.',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11.5),
                  height: 1.8,
                  color: AppColors.quietText,
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('التعديل في إيه؟'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final reason in _reasons)
                    _ReasonChip(
                      label: reason,
                      selected: _selected.contains(reason),
                      onTap: () => setState(() {
                        if (!_selected.remove(reason)) _selected.add(reason);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _FieldLabel('اكتب التفاصيل'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.sheetBorder),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: TextField(
                  controller: _details,
                  minLines: 4,
                  maxLines: 7,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: AppText.sans,
                    fontSize: context.sizes.f(12),
                    height: 1.7,
                    color: AppColors.heading,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'مثال: الدوالب عايزه بلون أفتح، وممكن أشيل الترسيحة '
                        'وأسيب السرير بس. تقدر تكتب أي تفاصيل تساعدنا نحسب صح.',
                    hintStyle: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(11.5),
                      height: 1.7,
                      color: AppColors.quieterText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('اللي هيحصل بعد كده'),
              const SizedBox(height: 10),
              const QuoteSteps(
                items: [
                  'طلبك بيوصل لفريق عمران مع العرض الحالي.',
                  'يراجعوا التعديل ويحسبوا السعر الجديد.',
                  'يوصلك عرض جديد وتقدر تقارن وتأكد.',
                ],
              ),
              const SizedBox(height: 14),
              QuoteNoteBar(
                text: 'العرض الحالي لسه شغال، تقدر تأكده في أي وقت قبل '
                    '${quoteDateFromIsoAr(data.doc.validUntil)}.',
              ),
              const SizedBox(height: 6),
              QuoteTextLink(
                label: 'مش عايز العرض خالص؟ ارفضه',
                onTap: _busy ? null : () => _reject(data),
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
                  label: 'ابعت طلب التعديل',
                  busy: _busy,
                  onTap: () => _submit(data),
                ),
                const SizedBox(height: 2),
                QuoteGhostButton(
                  label: 'رجوع للعرض',
                  onTap: () => context.pop(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppText.sans,
        fontSize: context.sizes.f(10.5),
        fontWeight: FontWeight.w700,
        color: AppColors.quietText,
      ),
    );
  }
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: selected ? AppColors.primary : AppColors.quietLine),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppText.sans,
            fontSize: context.sizes.f(11.5),
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.onDarkSoft : AppColors.body,
          ),
        ),
      ),
    );
  }
}
