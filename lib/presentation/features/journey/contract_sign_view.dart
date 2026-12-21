import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';
import '../../../widgets/omran_surfaces.dart';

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
                      Text('ملخص الطلب', style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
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
                      Text('ملخص الطلب', style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                      if (quoteRef != null && quoteRef!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('عرض سعر ${omranIsolate(quoteRef!)}',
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
                      Text('الدفعات', style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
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
                            Text('التسليم المتوقع',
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
                    Text('التوقيع', style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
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
                      Text('بعد التوقيع', style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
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
                        : Text('توقيع العقد',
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
                    label: Text('اقرأ العقد',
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

class _ContractHero extends StatelessWidget {
  const _ContractHero({
    required this.number,
    required this.signed,
    required this.workshopName,
    required this.customerName,
    this.issuedLabel,
    this.customerPhone,
  });

  final String number;
  final bool signed;
  final String workshopName;
  final String customerName;
  final String? issuedLabel;
  final String? customerPhone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.accentSoft],
        ),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // رقم العقد: المكان الوحيد اللي بيظهر فيه.
                    Text(
                      'عقد رقم ${omranIsolate(number)}',
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading),
                    ),
                    if (issuedLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(issuedLabel!,
                            style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              OmranStatusPill(
                label: signed ? 'اتوقّع' : 'جاهز للتوقيع',
                tone: signed ? OmranPillTone.success : OmranPillTone.warm,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          _PartyRow(label: 'الورشة', value: workshopName, side: 'الطرف الأول'),
          _PartyRow(
            label: 'العميل',
            value: customerName,
            side: 'الطرف التاني',
            meta: customerPhone == null ? null : omranPhone(customerPhone!),
            last: true,
          ),
        ],
      ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.label,
    required this.value,
    required this.side,
    this.meta,
    this.last = false,
  });

  final String label;
  final String value;
  final String side;
  final String? meta;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppText.of(context)
                      .body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.heading),
                ),
                // الموبايل سطر تحت الاسم، مش ملزوق بنقطة في نص السطر.
                if (meta != null && meta!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      omranIsolate(meta!),
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s6),
          Text(side, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// جدول ملخص الطلب: بند / كمية / مبلغ، وسطر الإجمالي مفصول بخط.
class _OrderTable extends StatelessWidget {
  const _OrderTable({required this.lines, required this.total});

  final List<OmranContractLine> lines;
  final String total;

  @override
  Widget build(BuildContext context) {
    final head = AppText.of(context).caption.copyWith(color: AppColors.muted);
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 5, child: Text('البند', style: head)),
            const SizedBox(width: AppSpace.s6),
            SizedBox(width: AppSize.contractColQty, child: Text('الكمية', style: head)),
            const SizedBox(width: AppSpace.s6),
            SizedBox(
              width: 92,
              child: Text('المبلغ (ج.م)', style: head, textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        const Divider(height: 1, color: AppColors.hairline),
        for (final l in lines)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s9),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.dividerSoft)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    l.title,
                    style: AppText.of(context)
                        .body.copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.heading),
                  ),
                ),
                const SizedBox(width: AppSpace.s6),
                SizedBox(
                  width: 56,
                  child: Text(l.qty ?? '',
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                ),
                const SizedBox(width: AppSpace.s6),
                SizedBox(
                  width: 92,
                  child: Text(
                    l.amount ?? '',
                    textAlign: TextAlign.end,
                    style: AppText.of(context)
                        .body.copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.heading),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('الإجمالي', style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
            const Spacer(),
            Text(total, style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
          ],
        ),
      ],
    );
  }
}

/// جدول الدفعات: الدفعة / النسبة / المبلغ / الحالة.
class _PaymentsTable extends StatelessWidget {
  const _PaymentsTable({required this.payments});

  final List<OmranContractPayment> payments;

  @override
  Widget build(BuildContext context) {
    final head = AppText.of(context).caption.copyWith(color: AppColors.muted);
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 4, child: Text('الدفعة', style: head)),
            SizedBox(width: AppSize.contractColPercent, child: Text('النسبة', style: head)),
            SizedBox(
              width: 88,
              child: Text('المبلغ (ج.م)', style: head, textAlign: TextAlign.end),
            ),
            SizedBox(
              width: 72,
              child: Text('الحالة', style: head, textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        const Divider(height: 1, color: AppColors.hairline),
        for (final p in payments)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s9),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.dividerSoft)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.title,
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                            color: AppColors.heading),
                      ),
                      if (p.note != null)
                        Text(p.note!, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 34,
                  child: Text(p.percent ?? '',
                      style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading)),
                ),
                SizedBox(
                  width: 88,
                  // المبلغ ووحدته سطر واحد دايمًا: «ج.م» ما بتنزلش تحت.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      p.amount,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.of(context)
                          .cardTitle.copyWith(color: AppColors.heading),
                    ),
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    // الحالة ممكن تكون كلمتين — بتصغر بدل ما تتقطع.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: OmranStatusPill(label: p.state, tone: p.tone),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final OmranContractStat stat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s10),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.iconSquareBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stat.value,
              style: AppText.of(context)
                  .sectionTitle.copyWith(color: AppColors.heading)
                  ),
          const SizedBox(height: AppSpace.s2),
          Text(stat.label, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// كارت التوقيع: حالتين — قبل التوقيع (مساحة توقيع) وبعده (الاسم والتاريخ).
class _SignatureBox extends StatelessWidget {
  const _SignatureBox({
    required this.signed,
    required this.onTap,
    this.signedName,
    this.signedLine,
  });

  final bool signed;
  final VoidCallback? onTap;
  final String? signedName;
  final String? signedLine;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return InkWell(
      onTap: signed ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s14, vertical: AppSpace.s18),
        decoration: BoxDecoration(
          color: signed ? AppColors.successBg : AppColors.cardTop,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(
            color: signed ? AppColors.successBorder : AppColors.dashedBorder,
            width: AppBorder.focus,
          ),
        ),
        child: Column(
          children: [
            Icon(
              signed ? Icons.verified_rounded : Icons.draw_outlined,
              size: AppIconSize.xl,
              color: signed ? AppColors.success : AppColors.labelSection,
            ),
            const SizedBox(height: AppSpace.s6),
            if (!signed) ...[
              Text('وقّع هنا بإصبعك',
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.labelSection)),
              const SizedBox(height: AppSpace.s14),
              Container(height: 1, color: AppColors.dashedBorder),
              const SizedBox(height: AppSpace.s6),
              Text('الاسم اللي هيتكتب على العقد', style: text.caption.copyWith(color: AppColors.muted)),
            ] else ...[
              Text(signedName ?? '', style: text.cardTitle.copyWith(color: AppColors.heading)),
              if (signedLine != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(signedLine!, style: text.caption.copyWith(color: AppColors.muted)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step});

  final String index;
  final OmranAfterStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.warmBorder),
            ),
            alignment: Alignment.center,
            child: Text(index,
                style: AppText.of(context)
                    .cardTitle.copyWith(color: AppColors.heading)
                    .copyWith(color: AppColors.labelSection)),
          ),
          const SizedBox(width: AppSpace.s9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title,
                    style: AppText.of(context).body.copyWith(color: AppColors.body)),
                if (step.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(step.note!, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                  ),
              ],
            ),
          ),
        ],
      ),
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
