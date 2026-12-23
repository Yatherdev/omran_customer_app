import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/workshop_info.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/formatters.dart';
import '../../../widgets/app_feedback.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';

class ProofReviewScreen extends ConsumerWidget {
  const ProofReviewScreen({
    super.key,
    required this.requestId,
    this.paymentId = '',
  });

  final String requestId;

  /// الدفعة اللي العميل رفع إثباتها. فاضية = الشاشة اتفتحت من غير رقم
  /// دفعة، فبنرجع للمقدم (السلوك القديم) بدل ما نعرض صفر.
  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // الدفعة اللي بتيجي بالـid (تصنيع/تسليم) بتتقرا بالـid، مش بدفعة المقدم.
    final paymentAsync = paymentId.isEmpty
        ? ref.watch(depositPaymentProvider(requestId))
        : ref.watch(orderPaymentProvider(paymentId));
    final payment = paymentAsync.valueOrNull;
    final orderNumber = ref.watch(orderNumberProvider(requestId)).valueOrNull;
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final hours = configValue(config, 'proof_hold_hours');
    final whatsapp = configValueOr(
      config,
      'whatsapp',
      WorkshopInfo.whatsappDial,
    );

    // 1) بيتحمّل: قبل كده كان «المبلغ ٠ ج.م» بيظهر وهو بيتحمّل.
    if (paymentAsync.isLoading && !paymentAsync.hasValue) {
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
          automaticallyImplyLeading: false,
          title: const Text('إرسال التحويل'),
        ),
        body: const AppLoadingView(),
      );
    }

    // 2) فشل تحميل الدفعة: رسالة عربية + كود + «جرّب تاني».
    if (paymentAsync.hasError && !paymentAsync.hasValue) {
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
          automaticallyImplyLeading: false,
          title: const Text('إرسال التحويل'),
        ),
        body: AppErrorState(
          failure: AppErrorReporter.instance.report(
            screen: 'proof_review_screen',
            operation: 'load_deposit_payment',
            error: paymentAsync.error!,
            stack: paymentAsync.stackTrace,
          ),
          onRetry: () {
            // نفس حاجة الشاشة بتراقبها: الدفعة نفسها (مش العربون بس).
            ref.invalidate(orderPaymentProvider(paymentId));
            ref.invalidate(depositPaymentProvider(requestId));
          },
        ),
      );
    }

    // 3) مفيش دفعة: الشاشة مش هتعرض صفر ولا طريقة دفع مش معروفة.
    if (payment == null) {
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
          automaticallyImplyLeading: false,
          title: const Text('إرسال التحويل'),
        ),
        body: AppEmptyState(
          title: 'مفيش تحويل مسجل',
          message:
              'مفيش دفعة مربوطة بالطلب ده دلوقتي. '
              'افتح صفحة دفعات الطلب وشوف المطلوب منك.',
          icon: Icons.receipt_long_outlined,
          actionLabel: 'دفعات الطلب',
          onAction: () =>
              context.pushReplacement('/request/$requestId/payments'),
        ),
      );
    }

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
        automaticallyImplyLeading: false,
        title: const Text('إرسال التحويل'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.dashedLine),
                ),
                child: const Icon(
                  Icons.schedule,
                  size: 24,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                payment.method == 'cash_at_workshop'
                    ? 'سجّلنا إنك هتدفع كاش في الورشة'
                    : payment.state == 'under_review'
                    ? 'تم رفع التحويل'
                    : 'لسه محتاج ترفع صورة التحويل',
                style: AppText.of(
                  context,
                ).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: 8),
              Text(
                payment.method == 'cash_at_workshop'
                    ? 'هتدفع في الورشة وقت الاستلام، ومش محتاج ترفع أي حاجة.'
                    : payment.state == 'under_review'
                    ? 'بنراجع التحويل وبنأكدلك في أقرب وقت، '
                          'غالبًا خلال ${toArabicDigits('${hours.isEmpty ? 24 : hours}')} ساعة'
                    : 'من غير صورة التحويل مش قادرين نأكد الدفعة.',
                textAlign: TextAlign.center,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.quietText),
              ),
              const SizedBox(height: 24),
              PaymentCard(
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'المبلغ',
                      value: egpText(payment.amountEgp),
                    ),
                    const Divider(height: 1, color: AppColors.rowLine),
                    _SummaryRow(
                      label: 'الطريقة',
                      value: payment.method == 'vodafone_cash'
                          ? 'فودافون كاش'
                          : payment.method == 'instapay'
                          ? 'إنستاباي'
                          : 'كاش في الورشة',
                    ),
                    const Divider(height: 1, color: AppColors.rowLine),
                    _SummaryRow(
                      label: 'رقم الطلب',
                      value: (orderNumber ?? '').isEmpty
                          ? ltrIsolate(orderRef(requestId))
                          : orderNumber!,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => context.pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'رجوع للطلب',
                    style: AppText.of(
                      context,
                    ).body.copyWith(color: AppColors.onDarkSoft),
                  ),
                ),
              ),
              if (whatsapp.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$whatsapp'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(
                    'كلّمنا على واتساب',
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Text(
            label,
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.quietText),
          ),
          const Spacer(),
          Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Text(
              value,
              style: AppText.of(
                context,
              ).body.copyWith(color: AppColors.heading),
            ),
          ),
        ],
      ),
    );
  }
}
