import 'package:flutter/material.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'payment_proof_controller.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';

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
  String? _error;

  bool get _busy =>
      ref.watch(paymentProofFlowProvider(widget.requestId)).busy;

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
            ? AppLocalizations.of(context).photosPermissionNeeded
            : AppLocalizations.of(context).cannotOpenPhotos,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).cannotOpenPhotos);
      }
    }
  }

  Future<void> _send() async {
    final img = _image;
    if (img == null || _busy) return;
    setState(() => _error = null);
    final failure = await ref
        .read(paymentProofFlowProvider(widget.requestId).notifier)
        .submit(
          paymentId: widget.paymentId,
          bytes: await img.readAsBytes(),
          reference: _refController.text.trim().isEmpty
              ? null
              : _refController.text.trim(),
        );
    if (!mounted) return;
    if (failure != null) {
      // سبب الرفض الحقيقي من السيرفر بدل رسالة عامة.
      setState(() => _error = failure.message);
      return;
    }
    // رقم الدفعة بيمشي معانا: شاشة التأكيد بتعرض الدفعة اللي اترفع
    // إثباتها، مش المقدم دايماً.
    context.pushReplacement(
      '/pay/${widget.requestId}/review?payment=${widget.paymentId}',
    );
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
        title: Text(AppLocalizations.of(context).uploadTransferImage),
        iconTheme: const IconThemeData(color: AppColors.heading),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s16),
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
                          size: AppIconSize.xxxl,
                          color: AppColors.accent,
                        ),
                        SizedBox(height: AppSpace.s8),
                        Text(
                          AppLocalizations.of(context).tapToUploadTransfer,
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.heading),
                        ),
                        SizedBox(height: AppSpace.s4),
                        Text(
                          AppLocalizations.of(context).oneImageOnly,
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
                          label: AppLocalizations.of(context).removeImage,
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
                                size: AppIconSize.sm,
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            AppLocalizations.of(context).transferRefOptional,
            style: AppText.of(
              context,
            ).caption.copyWith(color: AppColors.quietText),
          ),
          const SizedBox(height: AppSpace.s6),
          TextField(
            controller: _refController,
            keyboardType: TextInputType.number,
            textDirection: ui.TextDirection.ltr,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s12,
                vertical: AppSpace.s12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.thumb),
                borderSide: const BorderSide(color: AppColors.quietLine),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.thumb),
                borderSide: const BorderSide(color: AppColors.quietLine),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              _error!,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.deepError),
            ),
          ],
          const SizedBox(height: AppSpace.s24),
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
                  borderRadius: BorderRadius.circular(AppRadius.control),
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
                      AppLocalizations.of(context).sendProof,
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
