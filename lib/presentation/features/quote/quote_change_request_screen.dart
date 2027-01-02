// طلب تعديل على العرض.
// قبل كده مفيش أي واجهة بتستخدم quote_respond(action: ask_change) —
// العميل كان قدامه «موافق على العرض» بس.
import 'package:flutter/material.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_localization.dart';
import 'quote_shared.dart';
import 'quote_view_data.dart';
import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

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
      showOmranToast(context, AppLocalizations.of(context).changeRequestEmpty);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(widget.versionId, 'ask_change', reason: reason);
      // السبب بقى متخزن مع العرض في نفس العملية — مفيش رسالة شات
      // ممكن تفشل ويسيب الطلب من غير سبب.
      if (!mounted) return;
      showOmranToast(
        context,
        AppLocalizations.of(context).changeRequestSent,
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
      showOmranToast(context, failure.message);
    }
  }

  /// رفض العرض — موجود في الـRPC (reject) وكان من غير أي زرار في الواجهة.
  Future<void> _reject(QuoteViewData data) async {
    if (_busy) return;
    final confirmed = await showOmranConfirm(
      context,
      title: AppLocalizations.of(context).rejectQuoteTitle,
      message: AppLocalizations.of(context).rejectQuoteMessage,
      confirmLabel: AppLocalizations.of(context).rejectQuote,
      cancelLabel: AppLocalizations.of(context).back,
      tone: OmranDialogTone.danger,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(quoteRepositoryProvider)
          .respondToQuote(widget.versionId, 'reject');
      if (!mounted) return;
      showOmranToast(context, AppLocalizations.of(context).quoteRejected);
      context.pop();
    } catch (e) {
      final failure = AppErrorReporter.instance.report(
        screen: 'quote_change_request_screen',
        operation: 'respond_quote_reject',
        error: e,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      showOmranToast(context, failure.message);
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
        title: Text(AppLocalizations.of(context).changeRequestTitle),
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
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 16),
            children: [
              Text(
                l10n.changeRequestHeading,
                style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                l10n.changeRequestIntro,
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              const SizedBox(height: AppSpace.s16),
              _FieldLabel(l10n.whatToChange),
              const SizedBox(height: AppSpace.s8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final reason in _reasons)
                    _ReasonChip(
                      label: localizedQuoteReason(reason, isArabic: f.isArabic),
                      selected: _selected.contains(reason),
                      onTap: () => setState(() {
                        if (!_selected.remove(reason)) _selected.add(reason);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              _FieldLabel(l10n.writeDetails),
              const SizedBox(height: AppSpace.s8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.banner),
                  border: Border.all(color: AppColors.sheetBorder),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s6),
                child: TextField(
                  controller: _details,
                  minLines: 4,
                  maxLines: 7,
                  textAlign: TextAlign.start,
                  style: AppText.of(context).caption.copyWith(color: AppColors.heading),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: l10n.changeDetailsHint,
                    hintStyle: AppText.of(context).caption.copyWith(color: AppColors.quieterText),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s18),
              _FieldLabel(l10n.whatHappensNext),
              const SizedBox(height: AppSpace.s10),
              QuoteSteps(
                items: [
                  l10n.changeStep1,
                  l10n.changeStep2,
                  l10n.changeStep3,
                ],
              ),
              const SizedBox(height: AppSpace.s14),
              QuoteNoteBar(
                text: l10n.currentOfferOpenUntil(
                  quoteDateFromIso(f, data.doc.validUntil),
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              QuoteTextLink(
                label: l10n.dontWantOffer,
                onTap: _busy ? null : () => _reject(data),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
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
                  label: l10n.sendChangeRequest,
                  busy: _busy,
                  onTap: () => _submit(data),
                ),
                const SizedBox(height: AppSpace.s2),
                QuoteGhostButton(
                  label: l10n.backToOffer,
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
      style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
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
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.iconSquare),
          border: Border.all(color: selected ? AppColors.primary : AppColors.quietLine),
        ),
        child: Text(
          label,
          style: AppText.of(context).caption.copyWith(color: selected ? AppColors.onDarkSoft : AppColors.body),
        ),
      ),
    );
  }
}
