import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;

import '../../../core/workshop_info.dart';
import '../../../widgets/feedback.dart';
import '../../../core/app_error_reporter.dart';
import '../quote_doc/quote_document.dart';
import 'payment_data.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';


class TransferInstructionsScreen extends ConsumerWidget {
  const TransferInstructionsScreen({
    super.key,
    required this.requestId,
    required this.method,
  });

  final String requestId;
  final String method; // 'vodafone_cash' | 'instapay'

  bool get _isVodafone => method == 'vodafone_cash';

  /// نفس الشريط العلوي في الحالات الأربعة، عشان الشكل ما يتغيرش.
  AppBar _bar() => AppBar(
        backgroundColor: AppColors.surface,
        title: Text(_isVodafone ? 'فودافون كاش' : 'إنستاباي'),
        iconTheme: const IconThemeData(color: AppColors.heading),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = ref.watch(depositPaymentProvider(requestId));
    final configAsync = ref.watch(publicConfigProvider);
    final config = configAsync.valueOrNull;
    final pay = payment.valueOrNull;
    final amount = pay?.amountEgp ?? 0;
    final orderNo = ref.watch(orderNumberProvider(requestId)).valueOrNull ?? '';
    final cfgNumber =
        configValue(config, _isVodafone ? 'vodafone_number' : 'instapay_address');
    // رقم التليفون/المحفظة استثناء من قاعدة الأرقام العربي-هندية (ADR 004):
    // بيتكتب لاتيني وبترتيب LTR عشان العميل يقراه وينسخه صح.
    final display = cfgNumber.isEmpty
        ? (_isVodafone ? WorkshopInfo.vodafoneCashDial : WorkshopInfo.instapay)
        : cfgNumber;
    final copy = display;
    final whatsapp = configValueOr(config, 'whatsapp', WorkshopInfo.whatsappDial);

    // إعدادات التحويل لو فشلت بتتسجل، والشاشة بتكمل برسالة «تفاصيل التحويل
    // مش متاحة» اللي موجودة أصلاً تحت.
    ref.listen(publicConfigProvider, (_, next) {
      final error = next.error;
      if (error != null) {
        AppErrorReporter.instance.report(
          screen: 'transfer_screen',
          operation: 'load_public_config',
          error: error,
        );
      }
    });

    // 1) بيتحمّل: قبل كده كان المبلغ بيظهر صفر والزرار مقفول من غير سبب.
    if (payment.isLoading && !payment.hasValue) {
      return Scaffold(
        backgroundColor: AppColors.page,
        appBar: _bar(),
        body: const AppLoadingView(),
      );
    }

    // 2) فشل تحميل الدفعة: رسالة عربية + كود مختصر + «جرّب تاني».
    if (payment.hasError && !payment.hasValue) {
      return Scaffold(
        backgroundColor: AppColors.page,
        appBar: _bar(),
        body: AppErrorState(
          failure: AppErrorReporter.instance.report(
            screen: 'transfer_screen',
            operation: 'load_deposit_payment',
            error: payment.error!,
            stack: payment.stackTrace,
          ),
          onRetry: () => ref.invalidate(depositPaymentProvider(requestId)),
        ),
      );
    }

    // 3) مفيش دفعة مستحقة: بنقولها صريح بدل شاشة تحويل بمبلغ صفر.
    if (pay == null) {
      return Scaffold(
        backgroundColor: AppColors.page,
        appBar: _bar(),
        body: AppEmptyState(
          title: 'مفيش دفعة مستحقة',
          message: 'مفيش مبلغ مطلوب على الطلب ده دلوقتي. '
              'أي دفعة جديدة هتظهر في صفحة دفعات الطلب.',
          icon: Icons.payments_outlined,
          actionLabel: 'دفعات الطلب',
          onAction: () =>
              context.pushReplacement('/request/$requestId/payments'),
        ),
      );
    }

    // 4) البيانات موجودة: نفس الشاشة بالحرف زي ما هي.
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: _bar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // الاتجاه (أ): ورقة تعليمات رسمية — عنوان، رقم الطلب، المبلغ
                // والبيان والمحفظة، وبعدها خطوات التحويل.
                Row(
                  children: [
                    Text(
                      'تعليمات تحويل',
                      style: TextStyle(
                        fontSize: context.sizes.f(13.5),
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'طلب ${orderNo.isEmpty ? '—' : orderNo}',
                      style: TextStyle(
                        fontSize: context.sizes.f(10.5),
                        color: AppColors.quieterText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: AppColors.rowLine),
                const SizedBox(height: 10),
                _InfoRow(
                  label: 'المبلغ المطلوب',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        quoteNumAr(amount),
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: context.sizes.f(24),
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'ج.م',
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: context.sizes.f(11),
                          color: AppColors.quietText,
                        ),
                      ),
                    ],
                  ),
                ),
                _InfoRow(
                  label: 'البيان',
                  child: Text(
                    'الدفعة الأولى عند الاعتماد',
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: context.sizes.f(12),
                      color: AppColors.heading,
                    ),
                  ),
                ),
                if (display.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'تفاصيل التحويل مش متاحة حالياً. كلمنا وهنبعتلك الرقم على طول.',
                      style: TextStyle(
                        fontSize: context.sizes.f(12),
                        color: AppColors.quietText,
                      ),
                    ),
                  )
                else
                  _InfoRow(
                    label: _isVodafone ? 'رقم المحفظة' : 'عنوان إنستاباي',
                    child: Row(
                      children: [
                        Expanded(
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: Text(
                              display,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: context.sizes.f(14.2),
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading,
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: copy));
                            if (context.mounted) {
                              showOmranToast(context, 'تم النسخ');
                            }
                          },
                          child: Text(
                            'نسخ',
                            style: TextStyle(
                              fontSize: context.sizes.f(12),
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Container(height: 1, color: AppColors.rowLine),
                const SizedBox(height: 10),
                Text(
                  'خطوات التحويل',
                  style: TextStyle(
                    fontSize: context.sizes.f(12.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                  ),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == 2 ? 0 : 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}.',
                          style: TextStyle(
                            fontSize: context.sizes.f(12),
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            switch (i) {
                              0 => _isVodafone
                                  ? 'افتح تطبيق فودافون كاش وحوّل المبلغ'
                                  : 'افتح تطبيق إنستاباي وحوّل المبلغ',
                              1 =>
                                'اكتب رقم الطلب في خانة الملاحظات',
                              _ => 'ارفع صورة التحويل عشان نراجعها',
                            },
                            style: TextStyle(
                              fontSize: context.sizes.f(12),
                              height: 1.6,
                              color: AppColors.heading,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  'بعد ما تحوّل، ارفع صورة التحويل من الزر تحت عشان نراجعها ونأكد الدفعة.',
                  style: TextStyle(
                    fontSize: context.sizes.f(11),
                    height: 1.6,
                    color: AppColors.quietText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => context.pushReplacement(
                        '/pay/$requestId/proof?payment=${pay.id}',
                      ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text('رفعت التحويل',
                      style: TextStyle(
                          fontSize: context.sizes.f(15),
                          fontWeight: FontWeight.w700,
                          color: AppColors.onDarkSoft)),
                ),
              ),
              if (whatsapp.isNotEmpty)
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/$whatsapp'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text('اسألنا على واتساب',
                      style: TextStyle(
                          fontSize: context.sizes.f(12),
                          color: AppColors.primary)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}


/// صف «عنوان / قيمة» جوه ورقة التعليمات: العنوان صغير هادي، والقيمة تحته.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: context.sizes.f(11),
              color: AppColors.quietText,
            ),
          ),
          const SizedBox(height: 2),
          Align(alignment: AlignmentDirectional.centerStart, child: child),
        ],
      ),
    );
  }
}
