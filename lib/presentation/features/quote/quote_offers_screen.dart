// عروض السعر — قايمة العروض جوه الطلب، صف لكل أوضة.
//
// القرار: عروض منفصلة، كل أوضة عرض لوحدها، والقايمة جوه الطلب مش برّه.
// طلب فيه أكتر من عرض بيفتح هنا، والاعتماد بيتم لكل عرض لوحده.
import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'quote_document.dart';
import 'quote_shared.dart';
import '../new_request/room_localization.dart';
import '../new_request/section_content.dart';
import 'quote_history.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';

class QuoteOffersScreen extends ConsumerWidget {
  const QuoteOffersScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteHistoryProvider(requestId));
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
        title: Text(AppLocalizations.of(context).quotesTitle),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteHistoryProvider(requestId)),
        ),
        data: (all) {
          final rows = offersOf(all);
          if (rows.isEmpty) {
            return _empty(context);
          }
          // عرض واحد = مفيش قايمة، بندخل على العرض على طول.
          if (rows.length == 1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                context.pushReplacement('/quote/${rows.first.versionId}');
              }
            });
            return const QuoteLoading();
          }
          return _body(context, rows);
        },
      ),
    );
  }

  /// مفيش عروض لسه — مش خطأ، فمفيش زرار «جرّب تاني».
  Widget _empty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: AppIconSize.xxxl, color: AppColors.quieterText),
            const SizedBox(height: AppSpace.s10),
            Text(
              AppLocalizations.of(context).noQuotesYet,
              textAlign: TextAlign.center,
              style: AppText.of(context).body.copyWith(color: AppColors.heading),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              AppLocalizations.of(context).firstQuoteLandsHere,
              textAlign: TextAlign.center,
              style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
            ),
            const SizedBox(height: AppSpace.s14),
            QuoteGhostButton(
              label: AppLocalizations.of(context).backToRequest,
              onTap: () => context.pushReplacement('/request/$requestId'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, List<QuoteHistoryRow> rows) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 16),
            children: [
              Text(
                AppLocalizations.of(context).countQuoteOffers(
                  rows.length,
                  AppFormats.of(AppLocalizations.of(context).localeName),
                ),
                style: AppText.of(context).caption.copyWith(color: AppColors.labelSection),
              ),
              const SizedBox(height: AppSpace.s7),
              Text(
                AppLocalizations.of(context).yourRequestOffers,
                style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                AppLocalizations.of(context).offersExplain,
                style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
              ),
              const SizedBox(height: AppSpace.s14),
              QuoteCard(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s4),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      _OfferRow(
                        row: rows[i],
                        last: i == rows.length - 1,
                        onTap: () => context.push('/quote/${rows[i].versionId}'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              QuoteNoteBar(
                text: AppLocalizations.of(context).eachQuoteApprovedAlone,
              ),
              const SizedBox(height: AppSpace.s12),
              QuoteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).whenYouApproveRoomQuote,
                      style: AppText.of(context).caption.copyWith(color: AppColors.quietText),
                    ),
                    SizedBox(height: AppSpace.s10),
                    QuoteSteps(
                      items: [
                        AppLocalizations.of(context).quoteStepSealed,
                        AppLocalizations.of(context).quoteStepDeposit,
                        AppLocalizations.of(context).quoteStepComeBack,
                      ],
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
            child: QuoteGhostButton(
              label: AppLocalizations.of(context).backToRequest,
              onTap: () => context.pushReplacement('/request/$requestId'),
            ),
          ),
        ),
      ],
    );
  }
}

class _OfferRow extends StatelessWidget {
  const _OfferRow({
    required this.row,
    required this.last,
    required this.onTap,
  });

  final QuoteHistoryRow row;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    // الرقم على السطر ومعاه النسخة: «001033/26 · v2».
    final seal = '${quoteSealNo(f, row.offerNumber, row.issuedAt)}'
        ' · ${l10n.quoteVersionTag(f.digits(row.versionNo))}';
    final name = row.roomName.isEmpty
        ? l10n.quoteRowGeneric
        : localizedRoomName(
            l10n,
            roomKey: roomKeyFor(row.roomName),
            nameAr: row.roomName,
            isArabic: f.isArabic,
          );
    // المنتهي بيقول «انتهى»، والمقفول فعلًا (اتستبدل أو اترفض) بيقول «اتقفل».
    final meta = row.isAccepted
        ? l10n.quoteRowAccepted(seal)
        : row.isExpired
            ? l10n.quoteRowExpired(seal)
            : row.isClosed
                ? l10n.quoteRowClosed(seal)
                : l10n.quoteRowValidUntil(quoteDateFromIso(f, row.validUntil));
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s13),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.of(context).body.copyWith(color: AppColors.heading),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s7),
                      QuoteChip(
                        label: row.statusLabel(l10n),
                        tone: row.statusTone,
                        dot: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    meta,
                    style: AppText.of(context).caption.copyWith(color: AppColors.quieterText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            Text(
              quoteMoney(f, row.total),
              style: AppText.of(context).body.copyWith(color: row.isAccepted ? AppColors.quieterText : AppColors.heading),
            ),
            const SizedBox(width: AppSpace.s6),
            const Icon(Icons.chevron_right, size: AppIconSize.md, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}
