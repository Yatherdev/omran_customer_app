import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'dart:ui' as ui;

import '../../../core/workshop_info.dart';
import 'payment_data.dart';
import '../../../core/formatters.dart';
import '../../../widgets/feedback.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

class PaymentProofScreen extends ConsumerStatefulWidget {
  const PaymentProofScreen({
    super.key,
    required this.requestId,
    required this.paymentId,
  });

  final String requestId;
  final String paymentId;

  @override
  ConsumerState<PaymentProofScreen> createState() => _PaymentProofScreenState();
}

class _PaymentProofScreenState extends ConsumerState<PaymentProofScreen> {
  final _picker = ImagePicker();
  XFile? _image;
  final _refController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (f != null && mounted) setState(() => _image = f);
    } on PlatformException catch (e) {
      if (!mounted) return;
      // إذن الصور مرفوض: العميل هو اللي بيفتح الإعدادات.
      final denied =
          e.code.contains('access_denied') || e.code.contains('permission');
      setState(
        () => _error = denied
            ? 'التطبيق محتاج إذن الصور. افتح إعدادات الموبايل واسمح بيه.'
            : 'مش قادرين نفتح صور الموبايل، جرّب تاني.',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'مش قادرين نفتح صور الموبايل، جرّب تاني.');
      }
    }
  }

  Future<void> _send() async {
    final img = _image;
    if (img == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await img.readAsBytes();
      await ref
          .read(paymentRepositoryProvider)
          .submitPaymentProof(
            paymentId: widget.paymentId,
            requestId: widget.requestId,
            bytes: bytes,
            reference: _refController.text.trim().isEmpty
                ? null
                : _refController.text.trim(),
          );
      ref.invalidate(depositPaymentProvider(widget.requestId));
      if (widget.paymentId.isNotEmpty) {
        ref.invalidate(orderPaymentProvider(widget.paymentId));
      }
      if (mounted) {
        // رقم الدفعة بيمشي معانا: شاشة التأكيد بتعرض الدفعة اللي اترفع
        // إثباتها، مش المقدم دايماً.
        context.pushReplacement(
          '/pay/${widget.requestId}/review?payment=${widget.paymentId}',
        );
      }
    } catch (e) {
      logError('proof_screens._send', e);
      if (mounted) {
        setState(() {
          _busy = false;
          // سبب الرفض الحقيقي من السيرفر بدل رسالة عامة.
          _error = failureFrom(e, operation: 'submit_payment_proof').message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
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
        title: const Text('ارفع صورة التحويل'),
        iconTheme: const IconThemeData(color: AppColors.heading),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _pick,
            child: img == null
                ? Container(
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.cardTop,
                      border: Border.all(
                        color: AppColors.dashedLine,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: 28,
                          color: AppColors.accent,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'اضغط وارفع صورة التحويل',
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.heading),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'تقدر ترفع صورة واحدة',
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.quietText),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      ClipRect(
                        // معاينة محلية: الملف على الجهاز مش على الشبكة،
                        // فـImage.network على مسار محلي مايعرضش حاجة.
                        child: Image.file(
                          File(img.path),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 220,
                          errorBuilder: (_, __, ___) => Container(
                            height: 220,
                            color: AppColors.cardTop,
                            child: const Icon(
                              Icons.image,
                              size: 40,
                              color: AppColors.quietText,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Semantics(
                          button: true,
                          label: 'شيل الصورة',
                          child: GestureDetector(
                            onTap: () => setState(() => _image = null),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: AppColors.proofCloseBg,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            'رقم عملية التحويل (اختياري)',
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.quietText),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _refController,
            keyboardType: TextInputType.number,
            textDirection: ui.TextDirection.ltr,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: AppColors.quietLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: AppColors.quietLine),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.deepError),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: img == null || _busy ? null : _send,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.sheetBorder,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onDarkSoft,
                      ),
                    )
                  : Text(
                      'ابعت الإثبات',
                      style: AppText.of(
                        context,
                      ).cardTitle.copyWith(color: AppColors.onDarkSoft),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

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
