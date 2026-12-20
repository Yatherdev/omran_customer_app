// عروض السعر — قايمة العروض جوه الطلب، صف لكل أوضة.
//
// القرار: عروض منفصلة، كل أوضة عرض لوحدها، والقايمة جوه الطلب مش برّه.
// طلب فيه أكتر من عرض بيفتح هنا، والاعتماد بيتم لكل عرض لوحده.
import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../core/theme/theme.dart';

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
        title: const Text('عروض السعر'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const QuoteLoading(),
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 28, color: AppColors.quieterText),
            const SizedBox(height: 10),
            Text(
              'لسه مفيش عروض على الطلب ده',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(14),
                fontWeight: FontWeight.w700,
                color: AppColors.heading,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'أول ما الورشة تبعت عرض، هتلاقيه هنا.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(11.5),
                height: 1.7,
                color: AppColors.quietText,
              ),
            ),
            const SizedBox(height: 14),
            QuoteGhostButton(
              label: 'رجوع للطلب',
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
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              Text(
                '${quoteNumAr(rows.length)} عروض',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(10.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelSection,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'عروض طلبك',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(24),
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'الطلب ممكن يكون ليه أكتر من عرض. افتح العرض اللي عايزه واعتمده — '
                'واعتماد أي عرض بيلغي باقي العروض.',
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(12.5),
                  height: 1.75,
                  color: AppColors.quietText,
                ),
              ),
              const SizedBox(height: 14),
              QuoteCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
              const SizedBox(height: 12),
              const QuoteNoteBar(
                text: 'كل عرض بيتعتمد لوحده، ومفيش اعتماد بعد انتهاء صلاحيته.',
              ),
              const SizedBox(height: 12),
              QuoteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'لما تعتمد عرض أوضة',
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(10.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.quietText,
                      ),
                    ),
                    SizedBox(height: 10),
                    QuoteSteps(
                      items: [
                        'العرض ده بيتقفل باسمك، وباقي العروض بتفضل مفتوحة زي ما هي.',
                        'بتدفع مقدم العرض ده لوحده، وتحسب على إجماليه هو.',
                        'تقدر ترجع للقايمة في أي وقت وتفتح عرض تاني.',
                      ],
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
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: QuoteGhostButton(
              label: 'رجوع للطلب',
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
    final name = row.roomName.isEmpty ? 'العرض' : row.roomName;
    final meta = row.isAccepted
        ? 'اتعتمد · عرض ${quoteSealNoAr(row.offerNumber, null)}'
        : row.isClosed
            ? 'اتقفل · عرض ${quoteSealNoAr(row.offerNumber, null)}'
            : 'صالح لحد ${quoteDateFromIsoAr(row.validUntil)}';
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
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
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(14),
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      QuoteChip(
                        label: row.statusAr,
                        tone: row.statusTone,
                        dot: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(9.5),
                      color: AppColors.quieterText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              quoteMoneyAr(row.total),
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(13.5),
                fontWeight: FontWeight.w700,
                color: row.isAccepted ? AppColors.quieterText : AppColors.heading,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 16, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}
