import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/workshop_info.dart';
import '../../../widgets/app_feedback.dart';
import '../../../core/app_error_reporter.dart';
import 'package:image_picker/image_picker.dart';

import 'payment_data.dart';
import 'payment_proof_controller.dart';
import 'transfer_proof_view.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/omran_dialogs.dart';

class TransferInstructionsScreen extends ConsumerStatefulWidget {
  const TransferInstructionsScreen({
    super.key,
    required this.requestId,
    required this.method,
    this.afterUploadVersion,
  });

  final String requestId;
  final String method; // 'vodafone_cash' | 'instapay'

  /// لما الشاشة تيجي من اعتماد عرض، بنكمّل على «تم اعتماد عرضك» بعد ما
  /// الإثبات يترفع وينجح. null في أي حالة تانية، وبنروح على شاشة المراجعة.
  final String? afterUploadVersion;

  @override
  ConsumerState<TransferInstructionsScreen> createState() => _TransferState();
}

class _TransferState extends ConsumerState<TransferInstructionsScreen> {
  final _picker = ImagePicker();
  XFile? _image;
  final _refController = TextEditingController();
  late String _method = widget.method;

  String get requestId => widget.requestId;
  bool get _isVodafone => _method == 'vodafone_cash';
  bool get _busy =>
      ref.watch(paymentProofFlowProvider(requestId)).busy;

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
            ? AppLocalizations.of(context).photosPermissionNeeded
            : AppLocalizations.of(context).cannotOpenPhotos,
      );
    } catch (e) {
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).cannotOpenPhotos);
      }
    }
  }

  Future<void> _send(OrderPayment pay) async {
    final img = _image;
    if (img == null || _busy) return;
    final failure = await ref
        .read(paymentProofFlowProvider(requestId).notifier)
        .submit(
          paymentId: pay.id,
          bytes: await img.readAsBytes(),
          reference: _refController.text.trim().isEmpty
              ? null
              : _refController.text.trim(),
          // نفس الطريقة اللي الشاشة بتعرض تفاصيلها — بتتسجل مع الإثبات
          // عشان المراجع يعرف العميل دفع بإيه.
          method: _method,
        );
    if (!mounted) return;
    if (failure != null) {
      showOmranToast(context, failure.message);
      return;
    }
    final String? approvedVersion = widget.afterUploadVersion;
    if (approvedVersion != null) {
      context.pushReplacement('/quote/$approvedVersion/approved');
      return;
    }
    context.pushReplacement('/pay/$requestId/review?payment=${pay.id}');
  }

  /// نفس الشريط العلوي في الحالات الأربعة، عشان الشكل ما يتغيرش.
  AppBar _bar() => AppBar(
    backgroundColor: AppColors.surface,
    title: Text(_isVodafone ? AppLocalizations.of(context).payVodafoneCash : AppLocalizations.of(context).payInstapay),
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
          title: AppLocalizations.of(context).noPaymentDue,
          message: AppLocalizations.of(context).transferNoAmountDue,
          icon: Icons.payments_outlined,
          actionLabel: AppLocalizations.of(context).requestPayments,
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
        amountLabel: AppLocalizations.of(context).amountDueLabel,
        amount: egpText(amount),
        amountNote: switch (pay.kind) {
          'deposit' => AppLocalizations.of(context).payFirstOnApproval,
          'making' => AppLocalizations.of(context).payManufacturing,
          'delivery' => AppLocalizations.of(context).payDelivery,
          _ => AppLocalizations.of(context).paymentDueGeneric,
        },
        instructions: configValue(config, 'instructions'),
        methods: [
          OmranPayMethod(
            id: 'vodafone_cash',
            label: AppLocalizations.of(context).payVodafoneCash,
            value: wallet,
            selected: _method == 'vodafone_cash',
          ),
          if (insta != null)
            OmranPayMethod(
              id: 'instapay',
              label: AppLocalizations.of(context).payInstapay,
              value: insta,
              selected: _method == 'instapay',
            ),
        ],
        onMethod: (id) => setState(() => _method = id),
        onUpload: _pick,
        onConfirm: () => _send(pay),
        fileName: _image?.name,
        busy: _busy,
        infoNote: AppLocalizations.of(context).afterTransferUpload,
        transferNumber: _refController.text,
        onTransferNumber: (v) => _refController.text = v,
        walletLabel: AppLocalizations.of(context).walletLabel,
        walletNumber: wallet,
        instapayLabel: AppLocalizations.of(context).payInstapay,
        instapayNumber: insta,
        transferNoteLabel: AppLocalizations.of(context).statementLabel,
        transferNote: 'دفعة أولى${orderNo.isEmpty ? '' : ' — طلب $orderNo'}',
        steps: [
          _isVodafone
              ? AppLocalizations.of(context).openVodafoneToSend
              : AppLocalizations.of(context).openInstapayToSend,
          AppLocalizations.of(context).putOrderNumberInNotes,
          AppLocalizations.of(context).uploadTransferToReview,
        ],
        onCopy: (value) async {
          await Clipboard.setData(ClipboardData(text: value));
          if (context.mounted) showOmranToast(context, AppLocalizations.of(context).copied);
        },
      ),
    );
  }
}
