import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_failure.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/omran_dialogs.dart';
import '../quote_doc/quote_document.dart';
import 'payment_data.dart';

/// بتفتح صورة إثبات التحويل بلينك موقّع مؤقت. لو اللينك فشل بتقول للعميل
/// السبب الحقيقي بدل «حصلت مشكلة».
Future<void> openPaymentProof(
  BuildContext context,
  WidgetRef ref,
  PaymentProofRow proof,
) async {
  if (!proof.hasImage) return;
  try {
    final url = await ref
        .read(paymentRepositoryProvider)
        .signedProofUrl(proof.storagePath);
    if (!context.mounted) return;
    if (url.isEmpty) {
      showOmranToast(context, 'مش قادرين نفتح صورة الإثبات دلوقتي، جرّب تاني.');
      return;
    }
    await openPhotoViewer(context, urls: <String>[url]);
  } catch (e) {
    if (!context.mounted) return;
    showOmranToast(
      context,
      failureFrom(e, operation: 'payment_proof_url').message,
    );
  }
}

/// دفعة مسجّلة على الطلب: المبلغ والنسبة وحالتها، وتحتها الرقم المرجعي
/// اللي العميل كتبه وقت التحويل وصورة الإثبات اللي رفعها.
///
/// الشاشة بتعرض اللي موجود بس: دفعة من غير إثبات بتظهر من غير سطر إثبات،
/// وإثبات من غير رقم بيكتب «مفيش رقم»، عشان مفيش سطر فاضي يلبّس على العميل.
class PaymentRecordTile extends ConsumerWidget {
  const PaymentRecordTile({
    super.key,
    required this.row,
    this.proofs = const <PaymentProofRow>[],
    this.mark,
    this.onUpload,
    this.showUploadAction = true,
  });

  final OrderPaymentRow row;

  /// إثباتات الدفعة، الأحدث الأول.
  final List<PaymentProofRow> proofs;

  /// علامة الحالة في نفس عمود كل الصفوف.
  final Widget? mark;

  /// بيروح لشاشة رفع الإثبات لنفس الدفعة. null = مفيش زرار.
  final VoidCallback? onUpload;

  /// الرفع تاني مسموح في الدفعات اللي لسه عليها دور، مش المدفوعة.
  final bool showUploadAction;

  PaymentProofRow? get _latest => proofs.isEmpty ? null : proofs.first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppText.of(context);
    final proof = _latest;
    final paidDate = formatDateAr(row.paidAt);
    final rejected = row.state == 'rejected' || proof?.state == 'rejected';
    final reason =
        ((row.rejectReason ?? '').isNotEmpty
                ? row.rejectReason!
                : (proof?.rejectReason ?? ''))
            .trim();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s12,
        AppSpace.s16,
        AppSpace.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.titleAr,
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      row.percent == null
                          ? row.subtitleAr
                          : '${row.subtitleAr} · ${quotePercentAr(row.percent)}',
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatEgp(row.amountEgp),
                    style: text.cardTitle.copyWith(color: AppColors.heading),
                  ),
                  if (row.stateAr.isNotEmpty && mark == null) ...[
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      row.stateAr,
                      style: text.caption.copyWith(
                        color: rejected
                            ? AppColors.danger
                            : row.state == 'paid'
                            ? AppColors.deepSuccess
                            : AppColors.warm,
                      ),
                    ),
                  ],
                ],
              ),
              if (mark != null) ...[
                const SizedBox(width: AppSpace.s8),
                mark!,
              ],
            ],
          ),
          if (paidDate.isNotEmpty && row.state == 'paid') ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              'اتدفعت في $paidDate',
              style: text.caption.copyWith(color: AppColors.quietText),
            ),
          ],
          if (proof != null) ...[
            const SizedBox(height: AppSpace.s10),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpace.s8),
            Row(
              children: [
                Text(
                  'رقم عملية التحويل',
                  style: text.caption.copyWith(color: AppColors.muted),
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    proof.hasReference ? proof.reference : 'الإثبات مرفوع، والرقم لسه ما اتسجلش',
                    textAlign: TextAlign.start,
                    style: text.caption.copyWith(
                      color: proof.hasReference
                          ? AppColors.heading
                          : AppColors.quieterText,
                    ),
                  ),
                ),
              ],
            ),
            if (proof.stateAr.isNotEmpty && row.state != 'paid') ...[
              const SizedBox(height: AppSpace.s4),
              Text(
                'الإثبات: ${proof.stateAr}',
                style: text.caption.copyWith(
                  color: proof.state == 'rejected'
                      ? AppColors.danger
                      : AppColors.warm,
                ),
              ),
            ],
            if (rejected && reason.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s4),
              Text(
                reason,
                style: text.caption.copyWith(color: AppColors.danger),
              ),
            ],
            if (proof.hasImage) ...[
              const SizedBox(height: AppSpace.s2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => openPaymentProof(context, ref, proof),
                  icon: const Icon(Icons.image_outlined, size: 16),
                  label: Text(
                    'شوف صورة الإثبات',
                    style: text.caption.copyWith(color: AppColors.primary),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ],
          if (showUploadAction && onUpload != null) ...[
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onUpload,
                icon: const Icon(Icons.file_upload_outlined, size: 16),
                label: Text(
                  rejected ? 'ارفع إثبات تاني' : 'ارفع إثبات الدفع',
                  style: text.caption.copyWith(color: AppColors.primary),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
