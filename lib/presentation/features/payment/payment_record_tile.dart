import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_failure.dart';
import '../../../core/formatters.dart';
import '../../../core/payment_names.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/omran_dialogs.dart';
import 'payment_data.dart';

const double _kTileIconSize = 16;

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
      showOmranToast(
        context,
        AppLocalizations.of(context).paymentProofOpenFailed,
      );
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
    final proof = _latest;
    final paidDate =
        AppFormats.of(AppLocalizations.of(context).localeName).date(row.paidAt);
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
          _RecordHeader(row: row, mark: mark, rejected: rejected),
          if (paidDate.isNotEmpty && row.state == 'paid') ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              AppLocalizations.of(context).paidOnDate(paidDate),
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.quietText),
            ),
          ],
          if (proof != null) ...[
            const SizedBox(height: AppSpace.s10),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: AppSpace.s8),
            _ProofBlock(
              proof: proof,
              row: row,
              rejected: rejected,
              reason: reason,
              onViewProof: () => openPaymentProof(context, ref, proof),
            ),
          ],
          if (showUploadAction && onUpload != null) ...[
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _TileTextButton(
                icon: Icons.file_upload_outlined,
                label: rejected
                    ? AppLocalizations.of(context).paymentProofUploadAgain
                    : AppLocalizations.of(context).paymentProofUpload,
                onPressed: onUpload!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// صف العنوان: اسم الدفعة والشرط، المبلغ، وعلامة الحالة في نفس العمود.
class _RecordHeader extends StatelessWidget {
  const _RecordHeader({
    required this.row,
    required this.rejected,
    this.mark,
  });

  final OrderPaymentRow row;
  final bool rejected;
  final Widget? mark;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                paymentKindTitleFor(row.kind, isArabic: f.isArabic),
                style: text.cardTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: AppSpace.s3),
              Text(
                paymentKindStageFor(row.kind, isArabic: f.isArabic),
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
              f.egp(row.amountEgp),
              style: text.cardTitle.copyWith(color: AppColors.heading),
            ),
            if (row.stateAr.isNotEmpty && mark == null) ...[
              const SizedBox(height: AppSpace.s3),
              Text(
                paymentStateLabel(l10n, row.state),
                style: text.caption.copyWith(
                  color: rejected
                      ? AppColors.danger
                      : row.state == 'paid'
                      ? AppColors.deepSuccess
                      : AppColors.primary,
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
    );
  }
}

/// رقم عملية التحويل وحالة الإثبات وسبب الرفض وصورة الإثبات.
class _ProofBlock extends StatelessWidget {
  const _ProofBlock({
    required this.proof,
    required this.row,
    required this.rejected,
    required this.reason,
    required this.onViewProof,
  });

  final PaymentProofRow proof;
  final OrderPaymentRow row;
  final bool rejected;
  final String reason;
  final VoidCallback onViewProof;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              AppLocalizations.of(context).transferReferenceLabel,
              style: text.caption.copyWith(color: AppColors.muted),
            ),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: Text(
                proof.hasReference
                    ? proof.reference
                    : AppLocalizations.of(context).paymentProofNoReferenceYet,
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
            AppLocalizations.of(context).proofStateLabel(
                proofStateLabel(AppLocalizations.of(context), proof.state)),
            style: text.caption.copyWith(
              color: proof.state == 'rejected'
                  ? AppColors.danger
                  : AppColors.primary,
            ),
          ),
        ],
        if (rejected && reason.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s4),
          Text(reason, style: text.caption.copyWith(color: AppColors.danger)),
        ],
        if (proof.hasImage) ...[
          const SizedBox(height: AppSpace.s2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _TileTextButton(
              icon: Icons.image_outlined,
              label: AppLocalizations.of(context).seeProofImage,
              onPressed: onViewProof,
            ),
          ),
        ],
      ],
    );
  }
}

/// زرار نصي صغير جوه الصف — بنفس شكل الأزرار التانية في الكارت.
class _TileTextButton extends StatelessWidget {
  const _TileTextButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: _kTileIconSize),
      label: Text(
        label,
        style: AppText.of(context).caption.copyWith(color: AppColors.primary),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

/// حالة الدفعة بلغة العميل. العربي زي ما هو، والإنجليزي من الـARB.
/// حالة إثبات التحويل بلغة الواجهة.
String proofStateLabel(AppLocalizations l10n, String state) => switch (state) {
  'under_review' => l10n.stateUnderReview,
  'approved' => l10n.stateApproved,
  'rejected' => l10n.statusRejected,
  _ => '',
};

String paymentStateLabel(AppLocalizations l10n, String state) =>
    switch (state) {
      'due' => l10n.stateDue,
      'under_review' => l10n.stateUnderReview,
      'paid' => l10n.statePaid,
      'rejected' => l10n.stateRejected,
      'cancelled' => l10n.stateCancelled,
      _ => '',
    };
