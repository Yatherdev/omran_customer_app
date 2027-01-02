import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/workshop_info.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../widgets/app_feedback.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';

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
          title: Text(AppLocalizations.of(context).transferTitle),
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
          title: Text(AppLocalizations.of(context).transferTitle),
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
          title: Text(AppLocalizations.of(context).transferTitle),
        ),
        body: AppEmptyState(
          title: AppLocalizations.of(context).noTransferRecorded,
          message: AppLocalizations.of(context).proofNoPayment,
          icon: Icons.receipt_long_outlined,
          actionLabel: AppLocalizations.of(context).requestPayments,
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
        title: Text(AppLocalizations.of(context).transferTitle),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32),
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
                  size: AppIconSize.xxl,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: AppSpace.s20),
              Text(
                payment.method == 'cash_at_workshop'
                    ? AppLocalizations.of(context).cashRegistered
                    : payment.state == 'under_review'
                    ? AppLocalizations.of(context).transferUploaded
                    : AppLocalizations.of(context).stillNeedTransferImage,
                style: AppText.of(
                  context,
                ).pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                payment.method == 'cash_at_workshop'
                    ? AppLocalizations.of(context).cashAtPickup
                    : payment.state == 'under_review'
                    ? AppLocalizations.of(context).proofReviewing(
                        hoursPhraseFor(
                          AppFormats.of(
                              AppLocalizations.of(context).localeName),
                          int.tryParse('${hours.isEmpty ? 24 : hours}') ?? 24,
                        ),
                      )
                    : AppLocalizations.of(context).noImageCannotConfirm,
                textAlign: TextAlign.center,
                style: AppText.of(
                  context,
                ).caption.copyWith(color: AppColors.quietText),
              ),
              const SizedBox(height: AppSpace.s24),
              PaymentCard(
                child: Column(
                  children: [
                    _SummaryRow(
                      label: AppLocalizations.of(context).amountLabel,
                      value: egpText(payment.amountEgp),
                    ),
                    const Divider(height: 1, color: AppColors.rowLine),
                    _SummaryRow(
                      label: AppLocalizations.of(context).methodLabel,
                      value: payment.method == 'vodafone_cash'
                          ? AppLocalizations.of(context).payVodafoneCash
                          : payment.method == 'instapay'
                          ? AppLocalizations.of(context).payInstapay
                          : AppLocalizations.of(context).payCashWorkshop,
                    ),
                    const Divider(height: 1, color: AppColors.rowLine),
                    _SummaryRow(
                      label: AppLocalizations.of(context).orderNumberLabel,
                      value: (orderNumber ?? '').isEmpty
                          ? ltrIsolate(orderRef(requestId))
                          : orderNumber!,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => context.pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  child: Text(
                    AppLocalizations.of(context).backToRequestShort,
                    style: AppText.of(
                      context,
                    ).body.copyWith(color: AppColors.onDarkSoft),
                  ),
                ),
              ),
              if (whatsapp.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$whatsapp'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(
                    AppLocalizations.of(context).talkOnWhatsapp,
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
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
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
