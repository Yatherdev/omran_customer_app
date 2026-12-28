import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/omran_kit.dart';
import '../../../widgets/omran_surfaces.dart';

part 'contract_sign_sections.dart';

/// بند في ملخص الطلب (أوضة/منتج + كمية + مبلغ). أي حقل فاضي بيتشال،
/// فمفيش صف بقيمة «٠» أو شرطة.
class OmranContractLine {
  const OmranContractLine({required this.title, this.qty, this.amount});

  final String title;
  final String? qty;
  final String? amount;
}

/// صف في جدول الدفعات.
class OmranContractPayment {
  const OmranContractPayment({
    required this.title,
    required this.amount,
    required this.state,
    required this.tone,
    this.percent,
    this.note,
  });

  final String title;

  /// «عند الاعتماد» / «وقت التصنيع» — سطر صغير تحت اسم الدفعة.
  final String? note;
  final String amount;
  final String state;
  final OmranPillTone tone;
  final String? percent;
}

/// خانة رقم (مدة تنفيذ / ضمان / استبدال).
class OmranContractStat {
  const OmranContractStat({required this.value, required this.label});
  final String value;
  final String label;
}

/// خطوة بعد التوقيع.
class OmranAfterStep {
  const OmranAfterStep({required this.title, this.note});
  final String title;
  final String? note;
}

/// «توقيع العقد» — تصميم من الأول على هوية عمران.
///
/// رقم العقد بيظهر مرة واحدة بس، جوه كارت العقد. كل صف/خانة بتتبني من
/// بيانات العقد، واللي مش موجود في البيانات مش بيتعرض.
class ContractSignView extends StatelessWidget {
  const ContractSignView({
    super.key,
    required this.number,
    required this.workshopName,
    required this.customerName,
    required this.lines,
    required this.total,
    required this.payments,
    required this.stats,
    required this.afterSign,
    required this.onRead,
    required this.onSign,
    this.issuedLabel,
    this.customerPhone,
    this.deliveryLabel,
    this.signed = false,
    this.signedName,
    this.signedLine,
    this.busy = false,
    this.quoteRef,
  });

  final String number;
  final String workshopName;
  final String customerName;
  final List<OmranContractLine> lines;
  final String total;
  final List<OmranContractPayment> payments;
  final List<OmranContractStat> stats;
  final List<OmranAfterStep> afterSign;
  final VoidCallback onRead;
  final VoidCallback onSign;
  final String? issuedLabel;
  final String? customerPhone;

  /// رقم عرض السعر لو موجود — سطر صغير في ملخص الطلب.
  final String? quoteRef;
  final String? deliveryLabel;
  final bool signed;
  final String? signedName;
  final String? signedLine;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              _ContractHero(
                number: number,
                issuedLabel: issuedLabel,
                signed: signed,
                workshopName: workshopName,
                customerName: customerName,
                customerPhone: customerPhone,
              ),
              const SizedBox(height: AppSpace.s12),
              if (lines.isEmpty)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context).orderSummary, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                      const SizedBox(height: AppSpace.s8),
                      Text(
                        'لسه مفيش بنود متسجلة على الطلب ده. الورشة بتضيف البنود '
                        'مع عرض السعر، وهتظهر هنا أول ما يتسجل.',
                        style: AppText.of(context)
                            .caption.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              if (lines.isNotEmpty)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context).orderSummary, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                      if (quoteRef != null && quoteRef!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(AppLocalizations.of(context).quoteRefLabel(omranIsolate(quoteRef!)),
                              style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                        ),
                      const SizedBox(height: AppSpace.s8),
                      _OrderTable(lines: lines, total: total),
                    ],
                  ),
                ),
              if (lines.isNotEmpty) const SizedBox(height: AppSpace.s12),
              if (payments.isNotEmpty)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context).paymentsSectionLabel, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                      const SizedBox(height: AppSpace.s8),
                      _PaymentsTable(payments: payments),
                    ],
                  ),
                ),
              if (payments.isNotEmpty) const SizedBox(height: AppSpace.s12),
              if (stats.isNotEmpty || deliveryLabel != null)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (stats.isNotEmpty)
                        Row(
                          children: [
                            for (var i = 0; i < stats.length; i++) ...[
                              if (i > 0) const SizedBox(width: AppSpace.s8),
                              Expanded(child: _StatTile(stat: stats[i])),
                            ],
                          ],
                        ),
                      if (deliveryLabel != null) ...[
                        const SizedBox(height: AppSpace.s8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(AppLocalizations.of(context).expectedDeliveryLabel,
                                style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                            const SizedBox(width: AppSpace.s7),
                            Expanded(
                              child: Text(
                                // مفيش تاريخ؟ «—» بدل سطر فاضي.
                                deliveryLabel!.trim().isEmpty
                                    ? '—'
                                    : deliveryLabel!,
                                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                                      color: AppColors.heading),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpace.s12),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).signatureLabel, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                    const SizedBox(height: AppSpace.s8),
                    _SignatureBox(
                      signed: signed,
                      signedName: signedName,
                      signedLine: signedLine,
                      onTap: busy ? null : onSign,
                    ),
                  ],
                ),
              ),
              if (afterSign.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context).afterSigning, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                      const SizedBox(height: AppSpace.s6),
                      for (var i = 0; i < afterSign.length; i++)
                        _StepRow(index: '${i + 1}', step: afterSign[i]),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // الشريط السفلي: ارتفاعه من محتواه، وتحته مساحة آمنة للجهاز.
        // مفيش ارتفاع ثابت بيزق المحتوى بره الشاشة.
        SafeArea(
          top: false,
          child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s10,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSize.button),
                  child: FilledButton(
                    onPressed: busy ? null : onSign,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                    child: busy
                        ? const SizedBox(
                            width: AppIconSize.lg,
                            height: AppIconSize.lg,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(AppColors.onAccent),
                            ),
                          )
                        : Text(AppLocalizations.of(context).contractSignatureTitle,
                            style: AppText.of(context)
                                .button
                                .copyWith(color: AppColors.onAccent)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSize.button),
                  child: OutlinedButton.icon(
                    onPressed: onRead,
                    icon: const Icon(Icons.description_outlined,
                        size: AppIconSize.md, color: AppColors.primary),
                    label: Text(AppLocalizations.of(context).readTheContract,
                        style: AppText.of(context)
                            .button
                            .copyWith(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(
                          color: AppColors.inputBorder, width: AppBorder.focus),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.button)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: child,
    );
  }
}

/// عزل الأرقام والكودات اللاتينية جوه نص عربي.
String omranIsolate(String value) => '\u2066$value\u2069';
