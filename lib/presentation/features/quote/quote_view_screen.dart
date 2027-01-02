import 'dart:math' as math;
import '../../../core/count_forms.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error_log.dart';
import '../../../data/payment_repository.dart';
import 'quote_confirm_sheet.dart';
import 'quote_document.dart';
import 'quote_pdf_export.dart';
import 'quote_shared.dart';
import 'quote_history.dart';
import 'quote_view_data.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../widgets/app_refresh.dart';
import '../../../../l10n/app_localizations.dart';

part 'quote_view_page.dart';

// S1: عرض السعر — the customer's quote screen.
//
// It renders ONE thing: [QuoteDocument]. The PDF is the same widget,
// rasterised. There is no second layout to drift from.
// البيانات في quote_view_data.dart، وتصدير الـPDF في quote_pdf_export.dart.

class QuoteViewScreen extends ConsumerStatefulWidget {
  const QuoteViewScreen({super.key, required this.versionId});

  final String versionId;

  @override
  ConsumerState<QuoteViewScreen> createState() => _QuoteViewScreenState();
}

class _QuoteViewScreenState extends ConsumerState<QuoteViewScreen> {
  final _keys = QuoteSheetKeys();
  bool _busy = false;

  /// السحب بين العروض: صفحة لكل عرض، والبداية على العرض اللي اتفتح.
  PageController? _pages;
  int _page = 0;

  /// نسخة العرض المعروض دلوقتي — الاعتماد والتصدير بيشتغلوا عليها.
  String _version = '';

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  /// العرض المعتمد بيفضل لوحده على الشاشة. باقي العروض بتختفي من العرض بس
  /// وبتفضل في الداتا كسجل — مفيش حذف.
  List<QuoteHistoryRow> _visible(List<QuoteHistoryRow> rows) {
    final approved = <QuoteHistoryRow>[
      for (final row in rows)
        if (row.status == 'accepted') row,
    ];
    return approved.isEmpty ? rows : approved;
  }

  @override
  Widget build(BuildContext context) {
    final offersAsync = ref.watch(quoteOffersProvider(widget.versionId));
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _lightHeader(context, offersAsync),
            Expanded(child: _body(offersAsync)),
          ],
        ),
      ),
    );
  }

  /// هيدر فاتح: «عرض السعر» بالبني وقافل X جنبه — من غير أي شريط غامق.
  Widget _lightHeader(BuildContext context, AsyncValue<List<QuoteHistoryRow>> offers) {
    final l10n = AppLocalizations.of(context);
    final rows = offers.hasValue ? _visible(offers.value!) : const <QuoteHistoryRow>[];
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.closeQuote,
            icon: const Icon(Icons.close, size: AppIconSize.xl, color: AppColors.heading),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              l10n.quote,
              style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading),
            ),
          ),
          if (rows.length > 1)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                l10n.quotePageOf(
                  AppFormats.of(l10n.localeName).digits(_page + 1),
                  AppFormats.of(l10n.localeName).digits(rows.length),
                ),
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
            ),
        ],
      ),
    );
  }

  Widget _body(AsyncValue<List<QuoteHistoryRow>> offersAsync) {
    return offersAsync.when(
        loading: () => const AppLoadingBar(),
        error: (e, _) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteOffersProvider(widget.versionId)),
        ),
        data: (all) {
          final rows = _visible(all);
          final start =
              math.max(0, rows.indexWhere((r) => r.versionId == widget.versionId));
          _pages ??= PageController(initialPage: start);
          if (_page >= rows.length) _page = rows.length - 1;
          if (_page < 0) _page = 0;
          _version = rows[_page].versionId;
          final current = ref.watch(quoteViewProvider(_version));
          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: rows.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => _QuotePage(
                    versionId: rows[i].versionId,
                    number: i + 1,
                    total: rows.length,
                  ),
                ),
              ),
              if (rows.length > 1) _pagesDots(rows.length),
              current.when(
                loading: () => const SizedBox(height: 96),
                error: (e, _) => const SizedBox(height: 96),
                data: (data) => _actionPanel(data),
              ),
            ],
          );
        },
    );
  }

  /// نقط صغيرة تحت الورقة بتوري العميل هو في أنهي عرض.
  Widget _pagesDots(int count) {
    return Padding(
      // النقط على أرضية الصفحة، مش على الورقة: مسافة فوقها بتفصلها عن
      // حد الورقة اللي بتتقص عنده.
      padding: const EdgeInsets.only(top: AppSpace.s18, bottom: AppSpace.s8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _page
                    ? AppColors.brandOrange
                    : AppColors.quietLine,
              ),
            ),
        ],
      ),
    );
  }

  // actions

  Widget _actionPanel(QuoteViewData data) {
    final d = data.doc;
    final others = [
      for (var i = 1; i <= data.count; i++)
        if (i != data.index)
          quoteNum(AppFormats.of(AppLocalizations.of(context).localeName), i),
    ];

    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final (String? note, Color noteColor) = switch (d) {
      _ when d.isApproved => (l10n.approvedQuote, AppColors.deepSuccess),
      _ when d.isCancelled => (l10n.quoteCancelledNote, AppColors.deepError),
      _ when d.isExpired => (l10n.quoteExpiredAskNew, AppColors.deepError),
      _ => (null, AppColors.quietText),
    };

    final canApprove = !d.isApproved && !d.isCancelled && !d.isExpired;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (data.count > 1)
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.brandOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s7),
                    Expanded(
                      child: Text(
                        l10n.countQuoteSeveral(data.count, data.index, f),
                        style: AppText.of(context).body.copyWith(color: AppColors.heading),
                      ),
                    ),
                  ],
                ),
              if (data.count > 1) const SizedBox(height: AppSpace.s6),
              Text(
                data.count > 1
                    ? l10n.quoteApproveCancelsOthers(
                        f.digits(data.index),
                        others.join(f.isArabic ? ' و' : ' and '),
                      )
                    : l10n.quoteNoApprovalAfterExpiry,
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              Text(
                l10n.quoteApprovalIsFinal,
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              if (note != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  note,
                  style: AppText.of(context).caption.copyWith(color: noteColor),
                ),
              ],
              if (!d.isApproved && !d.isCancelled) ...[
                const SizedBox(height: AppSpace.s2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => context.push(
                      d.isExpired
                          ? '/quote/$_version/expired'
                          : '/quote/$_version/change',
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      d.isExpired ? l10n.quoteAskUpdated : l10n.quoteAskChange,
                      style: AppText.of(context).caption.copyWith(color: AppColors.accent),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.s8),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _Button(
                      // عرض واحد: مفيش رقم. أكتر من عرض: «اعتماد العرض ١ من ٢».
                      label: data.count > 1
                          ? l10n.approveQuoteOf(
                              f.digits(data.index),
                              f.digits(data.count),
                            )
                          : l10n.approveQuote,
                      filled: true,
                      onTap: canApprove ? () => _openConfirm(data) : null,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    flex: 2,
                    child: _Button(
                      label: l10n.downloadPdf,
                      icon: Icons.download,
                      filled: false,
                      onTap: _busy ? null : () => _exportPdf(data.doc),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Approval goes through the one existing path: the confirmation sheet,
  /// which calls submit_order (accepts, cancels the siblings, creates the
  /// deposit) and then opens the payment method screen.
  Future<void> _openConfirm(QuoteViewData data) async {
    final result = await showModalBottomSheet<SubmitOrderResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuoteConfirmSheet(
        snapshot: data.snapshot,
        repository: ref.read(paymentRepositoryProvider),
      ),
    );
    if (result == null || !mounted) return;
    ref.invalidate(quoteOffersProvider(widget.versionId));
    ref.invalidate(quoteViewProvider(_version));
    // الدفعة الأولى بطريقة تحويل: الإثبات جزء منها، فبنروح على شاشة الدفع
    // اللي فيها التحويل ورفع الإثبات. «تم اعتماد عرضك» بتتفتح بعد ما
    // الإثبات يترفع وينجح، مش قبله.
    if (kTransferMethods.contains(result.method)) {
      final String method = result.method == 'vodafone_cash'
          ? 'vodafone'
          : 'instapay';
      context.pushReplacement(
        '/pay/${data.snapshot.requestId}/$method'
        '?next=approved&version=$_version',
      );
      return;
    }
    // طريقة من غير تحويل: شاشة الاعتماد زي ما هي.
    context.pushReplacement(
      '/quote/$_version/approved',
      extra: result,
    );
  }

  // export

  Future<void> _exportPdf(QuoteDocumentData doc) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await shareQuotePdf(
        context,
        doc,
        _keys,
        footerStyle: AppPrint.of(context).meta,
      );
    } catch (e) {
      logError('quote_view_screen._exportPdf', e);
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).quotePdfFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
