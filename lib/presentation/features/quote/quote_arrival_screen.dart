// وصل عرض سعر جديد — الشاشة اللي بتفتح من إشعار «عرض السعر جاهز».
// قبل كده الإشعار كان بيفتح الطلب، والعميل كان لازم يدور على العرض بنفسه.
import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import '../new_request/room_localization.dart';
import '../new_request/section_content.dart';
import 'quote_shared.dart';
import 'quote_history.dart';
import 'quote_view_data.dart';
import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';

class QuoteArrivalScreen extends ConsumerStatefulWidget {
  const QuoteArrivalScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<QuoteArrivalScreen> createState() => _QuoteArrivalScreenState();
}

class _QuoteArrivalScreenState extends ConsumerState<QuoteArrivalScreen> {
  String? _versionId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    setState(() {
      _loading = true;
    });
    try {
      // الطلب ممكن يكون فيه عرض لكل أوضة: أكتر من عرض = القايمة،
      // عرض واحد = العرض نفسه على طول.
      final rows = offersOf(
        await ref.read(quoteHistoryProvider(widget.requestId).future),
      );
      if (!mounted) return;
      if (rows.length > 1) {
        context.pushReplacement('/request/${widget.requestId}/quotes');
        return;
      }
      final quote = await ref
          .read(quoteRepositoryProvider)
          .fetchQuoteForRequest(widget.requestId);
      final id = rows.isNotEmpty ? rows.first.versionId : quote?.version.id;
      if (!mounted) return;
      setState(() {
        _versionId = id;
        _loading = false;
      });
    } catch (e) {
      // الشاشة بتعرض QuoteErrorView لما مفيش نسخة، لكن الخطأ نفسه لازم يتسجل.
      AppErrorReporter.instance.report(
        screen: 'quote_arrival_screen',
        operation: 'resolve_latest_quote',
        error: e,
      );
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final versionId = _versionId;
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
      body: _loading
          ? const QuoteLoading()
          : versionId == null
              ? QuoteErrorView(onRetry: _resolve)
              : _body(versionId),
    );
  }

  Widget _body(String versionId) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final async = ref.watch(quoteViewProvider(versionId));
    return async.when(
      loading: () => const AppLoadingBar(),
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
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
                children: [
                  Text(
                    l10n.newQuoteArrived,
                    style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    l10n.quoteReadyToReview,
                    style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    l10n.quoteArrivalIntro,
                    style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
                  ),
                  const SizedBox(height: AppSpace.s14),
                  QuoteCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            expired
                                ? QuoteChip(
                                    label: l10n.quoteWasExpired,
                                    tone: QuoteChipTone.warn,
                                    dot: true,
                                  )
                                : QuoteChip(
                                    label: l10n.readyToReview,
                                    tone: QuoteChipTone.ok,
                                    dot: true,
                                  ),
                            const Spacer(),
                            Text(
                              l10n.quoteRowValidOffer(
                                quoteSealNo(f, d.offerNumber, d.issuedAt),
                              ),
                              style: AppText.of(context).body.copyWith(color: AppColors.heading),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.s12),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.rowLine,
                        ),
                        const SizedBox(height: AppSpace.s10),
                        QuoteRow(
                          label: l10n.theRoom,
                          value: d.roomName.isEmpty
                              ? '—'
                              : localizedRoomName(
                                  l10n,
                                  roomKey: roomKeyFor(d.roomName),
                                  nameAr: d.roomName,
                                  isArabic: f.isArabic,
                                ),
                          divider: true,
                        ),
                        QuoteRow(
                          label: l10n.quoteDate,
                          value: f.date(d.issuedAt?.toIso8601String()),
                          divider: true,
                        ),
                        QuoteRow(
                          label: l10n.itemsLabel,
                          value: l10n.countItems(d.items.length, f),
                          divider: true,
                        ),
                        QuoteRow(
                          label: l10n.quoteValidUntil,
                          value: quoteDateFromIso(f, d.validUntil),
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
                        QuoteAmountBlock(
                          label: l10n.quoteTotal,
                          amount: d.total,
                        ),
                        const SizedBox(height: AppSpace.s10),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.rowLine,
                        ),
                        const SizedBox(height: AppSpace.s4),
                        if (d.hasSplit)
                          QuotePaymentStages(
                            firstPercent: d.payFirstPercent,
                            firstAmount: d.payFirstEgp,
                            makingPercent: d.payMakingPercent,
                            makingAmount: d.payMakingEgp,
                            deliveryPercent: d.payDeliveryPercent,
                            deliveryAmount: d.payDeliveryEgp,
                            dueNow: 1,
                          )
                        else
                          QuoteRow(
                            label: l10n.paymentsLabel,
                            value: l10n.notSplitYet,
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
                          l10n.whatYouCanDoHere,
                          style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
                        ),
                        SizedBox(height: AppSpace.s10),
                        _ActionHint(
                          icon: Icons.receipt_long_outlined,
                          text: l10n.arrivalHint1,
                        ),
                        _ActionHint(
                          icon: Icons.edit_outlined,
                          text: l10n.arrivalHint2,
                        ),
                        _ActionHint(
                          icon: Icons.check_circle_outline,
                          text: l10n.arrivalHint3,
                          last: true,
                        ),
                      ],
                    ),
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
                      label: expired ? l10n.seeTheQuote : l10n.openTheQuote,
                      onTap: () => context.pushReplacement(
                        expired
                            ? '/quote/$versionId/expired'
                            : '/quote/$versionId',
                      ),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    QuoteGhostButton(
                      label: l10n.notNow,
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
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.s10),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.accent),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(
              text,
              style: AppText.of(context).caption.copyWith(color: AppColors.body),
            ),
          ),
        ],
      ),
    );
  }
}
