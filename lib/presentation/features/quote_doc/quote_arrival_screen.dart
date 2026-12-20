// وصل عرض سعر جديد — الشاشة اللي بتفتح من إشعار «عرض السعر جاهز».
// قبل كده الإشعار كان بيفتح الطلب، والعميل كان لازم يدور على العرض بنفسه.
import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../data/quote_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';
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
        title: const Text('عرض السعر'),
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
                  Text(
                    'عرض سعر جديد',
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(10.5),
                      letterSpacing: 1.1,
                      color: AppColors.quietText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'عرضك جاهز للمراجعة',
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(23),
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'فريق عمران راجع طلبك وحسب السعر. بص على البنود '
                    'والمواصفات، ولو كل حاجة تمام أكده عشان نبدأ التنفيذ.',
                    style: TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: context.sizes.f(11.5),
                      height: 1.75,
                      color: AppColors.quietText,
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
                        const SizedBox(height: 12),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.rowLine,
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
                          color: AppColors.rowLine,
                        ),
                        const SizedBox(height: 4),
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
                            label: 'الدفعات',
                            value: 'لسه متقسمتش',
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
                          'تقدر تعمل إيه هنا',
                          style: TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: context.sizes.f(10.5),
                            color: AppColors.quietText,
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
                          text: 'أكد العرض وادفع الدفعة الأولى عشان نبدأ',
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
                color: AppColors.page,
                border: Border(top: BorderSide(color: AppColors.hairline)),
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
                      label: 'مش دلوقتي',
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
          Icon(icon, size: 15, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppText.sans,
                fontSize: context.sizes.f(11.5),
                height: 1.6,
                color: AppColors.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
