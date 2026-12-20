// العرض انتهت صلاحيته.
// قبل كده الشاشة كانت بتقول «انتهت صلاحية العرض. اطلب عرض جديد» في سطر
// جوه لوحة الأزرار، والزرار نفسه مقفول: مفيش حاجة العميل يعملها.
import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/chat_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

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
      showOmranToast(context, 'وصل طلبك للورشة. هيبعتولك عرض محدّث بنفس البنود.');
      context.pop();
    } catch (e) {
      // قبل كده الخطأ كان بيتبلع: العميل يشوف «حصلت مشكلة» والسجل فاضي.
      final failure = AppErrorReporter.instance.report(
        screen: 'quote_expired_screen',
        operation: 'respond_quote_ask_change',
        error: e,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      showOmranToast(context, failure.message);
    }
  }

  /// «كلّم الفريق» بيفتح شات الطلب لو موجود، وإلا بيرجع للطلب نفسه.
  Future<void> _openChat(QuoteViewData data) async {
    final requestId = data.snapshot.requestId;
    try {
      // محادثة الطلب نفسه؛ لو لسه مفتحتش بتتفتح دلوقتي.
      final conversationId =
          await ref.read(chatRepositoryProvider).openRequestChat(requestId);
      if (!mounted) return;
      context.push('/chat/$conversationId');
    } catch (e) {
      AppErrorReporter.instance.report(
        screen: 'quote_expired_screen',
        operation: 'open_request_chat',
        error: e,
      );
      if (mounted) context.push('/request/$requestId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quoteViewProvider(widget.versionId));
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
                    color: AppColors.warningTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.schedule,
                    size: 24,
                    color: AppColors.warning,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'العرض ده انتهى',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(23),
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'العرض كان صالح لحد $validUntil. بعد المدة دي الأسعار بتتغير '
                'مع أسعار الخامات، فمش بنقدر نأكده زي ما هو.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(11.5),
                  height: 1.8,
                  color: AppColors.quietText,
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
                          'عرض ${quoteSealNoAr(d.offerNumber, d.issuedAt)}',
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(13),
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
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
                      valueColor: AppColors.quieterText,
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
                    Text(
                      'تقدر تعمل إيه',
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(10.5),
                        color: AppColors.quietText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'اطلب عرض محدّث، هيراجعوا الأسعار وهيبعتلك نفس البنود '
                      'بسعر اليوم في عرض جديد.',
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(11.5),
                        height: 1.8,
                        color: AppColors.body,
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
              Text(
                'طلبك نفسه لسه موجود، مفيش حاجة اتلغت.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(10.5),
                  color: AppColors.quieterText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
