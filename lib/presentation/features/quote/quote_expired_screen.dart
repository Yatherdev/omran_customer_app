// العرض انتهت صلاحيته.
// قبل كده الشاشة كانت بتقول «انتهت صلاحية العرض. اطلب عرض جديد» في سطر
// جوه لوحة الأزرار، والزرار نفسه مقفول: مفيش حاجة العميل يعملها.
import 'package:flutter/material.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/chat_repository.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import 'quote_view_data.dart';
import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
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
      showOmranToast(
        context,
        AppLocalizations.of(context).quoteExpiredSent,
      );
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
        title: Text(AppLocalizations.of(context).quote),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteViewProvider(widget.versionId)),
        ),
        data: (data) => _body(data),
      ),
    );
  }

  Widget _body(QuoteViewData data) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final d = data.doc;
    final validUntil = quoteDateFromIsoAr(d.validUntil);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 16),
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
                    size: AppIconSize.xxl,
                    color: AppColors.warning,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s14),
              Text(
                l10n.thisQuoteExpired,
                textAlign: TextAlign.center,
                style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                l10n.quoteExpiredBecause(validUntil),
                textAlign: TextAlign.center,
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              const SizedBox(height: AppSpace.s16),
              QuoteCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        QuoteChip(
                          label: l10n.quoteWasExpired,
                          tone: QuoteChipTone.warn,
                          dot: true,
                        ),
                        const Spacer(),
                        Text(
                          l10n.quoteRowValidOffer(quoteSealNo(f, d.offerNumber, d.issuedAt)),
                          style: AppText.of(context).body.copyWith(color: AppColors.heading),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s4),
                    QuoteRow(
                      label: l10n.quoteIssuedOn,
                      value: f.date(d.issuedAt?.toIso8601String()),
                      divider: true,
                    ),
                    QuoteRow(
                      label: l10n.quoteWasValidUntil,
                      value: validUntil,
                      divider: true,
                    ),
                    QuoteRow(
                      label: l10n.quoteTotalAtIssue,
                      value: quoteMoney(f, d.total),
                      valueColor: AppColors.quieterText,
                      divider: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              QuoteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.whatYouCanDo,
                      style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      l10n.askUpdatedExplain,
                      style: AppText.of(context).caption.copyWith(color: AppColors.body),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    QuotePrimaryButton(
                      label: l10n.askUpdatedQuote,
                      busy: _busy,
                      onTap: () => _askForNewQuote(data),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    QuoteGhostButton(
                      label: l10n.talkToTeam,
                      onTap: () => _openChat(data),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s14),
              Text(
                l10n.requestStillThere,
                textAlign: TextAlign.center,
                style: AppText.of(context).caption.copyWith(color: AppColors.quieterText),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
