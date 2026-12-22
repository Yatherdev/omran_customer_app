import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/workshop_info.dart';
import '../../../widgets/feedback.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/error_log.dart';
import 'payment_data.dart';
import 'transfer_proof_view.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

class TransferInstructionsScreen extends ConsumerStatefulWidget {
  const TransferInstructionsScreen({
    super.key,
    required this.requestId,
    required this.method,
  });

  final String requestId;
  final String method; // 'vodafone_cash' | 'instapay'

  @override
  ConsumerState<TransferInstructionsScreen> createState() => _TransferState();
}

class _TransferState extends ConsumerState<TransferInstructionsScreen> {
  final _picker = ImagePicker();
  XFile? _image;
  final _refController = TextEditingController();
  late String _method = widget.method;
  bool _busy = false;

  String get requestId => widget.requestId;
  bool get _isVodafone => _method == 'vodafone_cash';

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
      final denied =
          e.code.contains('access_denied') || e.code.contains('permission');
      showOmranToast(
        context,
        denied
            ? 'التطبيق محتاج إذن الصور. افتح إعدادات الموبايل واسمح بيه.'
            : 'مش قادرين نفتح صور الموبايل، جرّب تاني.',
      );
    } catch (e) {
      if (mounted) {
        showOmranToast(context, 'مش قادرين نفتح صور الموبايل، جرّب تاني.');
      }
    }
  }

  Future<void> _send(OrderPayment pay) async {
    final img = _image;
    if (img == null || _busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await img.readAsBytes();
      await ref
          .read(paymentRepositoryProvider)
          .submitPaymentProof(
            paymentId: pay.id,
            requestId: requestId,
            bytes: bytes,
            reference: _refController.text.trim().isEmpty
                ? null
                : _refController.text.trim(),
          );
      ref.invalidate(depositPaymentProvider(requestId));
      ref.invalidate(orderPaymentProvider(pay.id));
      if (mounted) {
        context.pushReplacement('/pay/$requestId/review?payment=${pay.id}');
      }
    } catch (e) {
      logError('transfer_screen._send', e);
      if (mounted) {
        setState(() => _busy = false);
        showOmranToast(
          context,
          failureFrom(e, operation: 'submit_payment_proof').message,
        );
      }
    }
  }

  /// نفس الشريط العلوي في الحالات الأربعة، عشان الشكل ما يتغيرش.
  AppBar _bar() => AppBar(
    backgroundColor: AppColors.surface,
    title: Text(_isVodafone ? 'فودافون كاش' : 'إنستاباي'),
    iconTheme: const IconThemeData(color: AppColors.heading),
  );

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(depositPaymentProvider(requestId));
    final configAsync = ref.watch(publicConfigProvider);
    final config = configAsync.valueOrNull;
    final pay = payment.valueOrNull;
    final amount = pay?.amountEgp ?? 0;
    final orderNo = ref.watch(orderNumberProvider(requestId)).valueOrNull ?? '';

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
          message:
              'مفيش مبلغ مطلوب على الطلب ده دلوقتي. '
              'أي دفعة جديدة هتظهر في صفحة دفعات الطلب.',
          icon: Icons.payments_outlined,
          actionLabel: 'دفعات الطلب',
          onAction: () =>
              context.pushReplacement('/request/$requestId/payments'),
        ),
      );
    }

    // 4) البيانات موجودة: الفيو الجديد فيه التعليمات كاملة + الرفع +
    // رقم العملية + التأكيد.
    final vodafone = configValue(config, 'vodafone_number');
    final instapay = configValue(config, 'instapay_address');
    final wallet = vodafone.isEmpty ? WorkshopInfo.vodafoneCashDial : vodafone;
    // إنستاباي بيظهر بس لو الإعدادات فيها عنوان. مفيش fallback لرقم تاني:
    // عرض رقم المحفظة مكان إنستاباي خطر — العميل يحوّل لحساب غلط.
    final insta = instapay.trim().isEmpty ? null : instapay;
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: _bar(),
      body: TransferProofView(
        amountLabel: 'المبلغ المطلوب',
        amount: egpText(amount),
        amountNote: switch (pay.kind) {
          'deposit' => 'الدفعة الأولى عند الاعتماد',
          'making' => 'دفعة التصنيع',
          'delivery' => 'دفعة التسليم',
          _ => 'الدفعة المطلوبة',
        },
        instructions: configValue(config, 'instructions'),
        methods: [
          OmranPayMethod(
            id: 'vodafone_cash',
            label: 'فودافون كاش',
            value: wallet,
            selected: _method == 'vodafone_cash',
          ),
          if (insta != null)
            OmranPayMethod(
              id: 'instapay',
              label: 'إنستاباي',
              value: insta,
              selected: _method == 'instapay',
            ),
        ],
        onMethod: (id) => setState(() => _method = id),
        onUpload: _pick,
        onConfirm: () => _send(pay),
        fileName: _image?.name,
        busy: _busy,
        infoNote: 'بعد ما تحوّل، ارفع صورة التحويل عشان نراجعها ونأكد الدفعة.',
        transferNumber: _refController.text,
        onTransferNumber: (v) => _refController.text = v,
        walletLabel: 'محفظة إلكترونية',
        walletNumber: wallet,
        instapayLabel: 'إنستاباي',
        instapayNumber: insta,
        transferNoteLabel: 'البيان',
        transferNote: 'دفعة أولى${orderNo.isEmpty ? '' : ' — طلب $orderNo'}',
        steps: [
          _isVodafone
              ? 'افتح تطبيق فودافون كاش وحوّل المبلغ'
              : 'افتح تطبيق إنستاباي وحوّل المبلغ',
          'اكتب رقم الطلب في خانة الملاحظات',
          'ارفع صورة التحويل عشان نراجعها',
        ],
        onCopy: (value) async {
          await Clipboard.setData(ClipboardData(text: value));
          if (context.mounted) showOmranToast(context, 'تم النسخ');
        },
      ),
    );
  }
}
