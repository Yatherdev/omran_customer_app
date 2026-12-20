// تم اعتماد عرضك — الشاشة اللي بتظهر بعد ما العميل يوافق ويدفع الدفعة الأولى.
// قبل كده الموافقة كانت بتوديه على طول لشاشة طريقة الدفع، ومفيش أي شاشة
// بتطمنه إن العرض اتقفل ولا بتقول له إيه اللي جاي.
import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'quote_document.dart';
import 'quote_shared.dart';
import 'quote_view_screen.dart';
import '../../../core/theme/theme.dart';
import '../payment/payment_data.dart';
import '../payment/workshop_visit_dialog.dart';

class QuoteApprovedScreen extends ConsumerWidget {
  const QuoteApprovedScreen({
    super.key,
    required this.versionId,
    this.result,
  });

  final String versionId;

  /// نتيجة submit_order. بتيجي من شاشة العرض وقت الموافقة؛ لو الشاشة
  /// اتفتحت من لينك مباشر بتبقى null والشاشة بتشتغل من بيانات العرض.
  final SubmitOrderResult? result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteViewProvider(versionId));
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
        title: const Text('تم الاعتماد'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const QuoteLoading(),
        error: (_, __) => QuoteErrorView(
          onRetry: () => ref.invalidate(quoteViewProvider(versionId)),
        ),
        data: (data) {
          // دفعة لسه مستنية: الزرار يفضل «ادفع الدفعة الأولى» حتى لو الشاشة
          // اتفتحت تاني بعد الاعتماد، ويودي على صفحة الدفعات.
          final due = ref
              .watch(myDuePaymentsProvider)
              .valueOrNull?[data.snapshot.requestId];
          return _body(context, data, hasDue: due != null);
        },
      ),
    );
  }

  Widget _body(BuildContext context, QuoteViewData data,
      {bool hasDue = false}) {
    final d = data.doc;
    final requestId = data.snapshot.requestId;
    final deposit = result?.deposit ?? d.depositEgp;
    final balance = result?.balance ?? d.balanceEgp;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              Center(
                child: QuoteStamp(
                  kind: QuoteStampKind.approved,
                  offerNumber: d.offerNumber,
                  issuedAt: d.issuedAt,
                  size: 96,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'تم اعتماد عرضك',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppText.sans,
                  fontSize: context.sizes.f(22),
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'العرض ${quoteSealNoAr(d.offerNumber, d.issuedAt)} اتاعتمد باسمك. '
                'باقي خطوة واحدة عشان نبدأ التنفيذ.',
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: QuoteAmountBlock(
                            label: 'الدفعة الأولى المطلوبة',
                            amount: deposit,
                          ),
                        ),
                        if (d.depositPercent != null)
                          QuoteChip(
                            label: quotePercentAr(d.depositPercent),
                            tone: QuoteChipTone.muted,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, thickness: 1, color: AppColors.rowLine),
                    const SizedBox(height: 4),
                    if (data.snapshot.hasSplit)
                      QuotePaymentStages(
                        firstPercent: data.snapshot.payFirstPercent,
                        firstAmount: data.snapshot.payFirstEgp ?? deposit,
                        makingPercent: data.snapshot.payMakingPercent,
                        makingAmount: data.snapshot.payMakingEgp,
                        deliveryPercent: data.snapshot.payDeliveryPercent,
                        deliveryAmount: data.snapshot.payDeliveryEgp,
                        dueNow: 1,
                      )
                    else ...[
                      QuoteRow(
                        label: 'من إجمالي',
                        value: quoteMoneyAr(d.total),
                        divider: true,
                      ),
                      QuoteRow(
                        label: 'الباقي عند التسليم',
                        value: quoteMoneyAr(balance),
                        divider: true,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              QuoteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'بعد ما توصل الدفعة الأولى',
                      style: TextStyle(
                        fontFamily: AppText.sans,
                        fontSize: context.sizes.f(10.5),
                        color: AppColors.quietText,
                      ),
                    ),
                    SizedBox(height: 10),
                    QuoteSteps(
                      items: [
                        'طلبك بيدخل على خط التصنيع.',
                        'بيوصلك صور لمراحل التسليم.',
                        'التركيب والضمان بيبدأ من يوم التسليم.',
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'نسخة العرض بالختم محفوظة في «طلباتي».',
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
                  label: result == null && !hasDue
                      ? 'افتح الطلب'
                      : 'ادفع الدفعة الأولى',
                  onTap: () {
                    if (result == null) {
                      context.push(hasDue
                          ? '/request/$requestId/payments'
                          : '/request/$requestId');
                      return;
                    }
                    // كاش في الورشة: رسالة زيارة بس — مفيش حجز ميعاد.
                    if (result!.method != 'vodafone_cash' &&
                        result!.method != 'instapay') {
                      showWorkshopVisitDialog(context);
                      return;
                    }
                    final route = switch (result!.method) {
                      'instapay' => '/pay/${result!.orderId}/instapay',
                      _ => '/pay/${result!.orderId}/vodafone',
                    };
                    context.pushReplacement(route);
                  },
                ),
                const SizedBox(height: 2),
                QuoteGhostButton(
                  label: 'أدفع بعدين',
                  onTap: () => context.pushReplacement('/request/$requestId'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
