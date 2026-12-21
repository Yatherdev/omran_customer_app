import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/kit/app_glyphs.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../data/finance_repository.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/app_skeleton.dart';
import '../glass/glass_kit.dart';

/// حسابي المالي: إجمالي المتعاقد عليه، طلباتي، آخر المدفوعات.
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeProvider);
    return GlassScaffold(
      title: 'حسابي المالي',
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpace.screenPadding),
          child: AppSkeletonList(rows: 3),
        ),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل حسابك',
          onRetry: () => ref.invalidate(financeProvider),
        ),
        data: (snapshot) => snapshot.isEmpty
            ? const AppEmptyState(
                title: 'مفيش حسابات لسه',
                message: 'لما يبدأ طلب، هتلاقي دفعاتك ومتبقيها هنا.',
                iconPaths: OmranIcons.money,
              )
            : _FinanceBody(snapshot: snapshot),
      ),
    );
  }
}

class _FinanceBody extends StatelessWidget {
  const _FinanceBody({required this.snapshot});

  final FinanceSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final gap = SizedBox(height: s.d(AppSpace.glassGap));
    final month = _activityMonth(snapshot);
    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        s.d(AppSpace.glassPadH),
        s.d(8),
        s.d(AppSpace.glassPadH),
        s.d(40),
      ),
      children: [
        _Hero(snapshot: snapshot, month: month),
        gap,
        Row(
          children: [
            GlassQuickAction(
              glyph: const AppGlyph.lucide(AppGlyphs.pay),
              label: 'ادفع',
              onTap: () {
                final due = snapshot.firstDue;
                if (due != null) {
                  context.push('/pay/${due.requestId}/proof');
                }
              },
            ),
            SizedBox(width: s.d(11)),
            GlassQuickAction(
              glyph: const AppGlyph.svg(OmranIcons.list),
              label: 'الدفعات',
              onTap: () {
                final due = snapshot.firstDue;
                if (due != null) {
                  context.push('/request/${due.requestId}/payments');
                }
              },
            ),
            SizedBox(width: s.d(11)),
            GlassQuickAction(
              glyph: const AppGlyph.lucide(AppGlyphs.receipt),
              label: 'الإيصالات',
              onTap: () => context.push('/account/receipts'),
            ),
            SizedBox(width: s.d(11)),
            GlassQuickAction(
              glyph: const AppGlyph.lucide(AppGlyphs.warranty),
              label: 'الضمان',
              onTap: () => context.push('/account/warranties'),
            ),
          ],
        ),
        gap,
        GlassSectionHeader(
          title: 'طلباتي',
          link: 'عرض الكل',
          onLink: () => context.go('/requests'),
        ),
        SizedBox(height: s.d(AppSpace.glassGapSmall)),
        GlassCard(
          child: Column(
            children: [
              for (var i = 0; i < snapshot.requests.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: AppColors.glassLine),
                _RequestRow(row: snapshot.requests[i]),
              ],
            ],
          ),
        ),
        gap,
        GlassSectionHeader(title: 'آخر المدفوعات', link: month),
        SizedBox(height: s.d(AppSpace.glassGapSmall)),
        GlassCard(
          child: Column(
            children: [
              for (var i = 0; i < snapshot.recentPayments.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: AppColors.glassLine),
                _PaymentRow(row: snapshot.recentPayments[i]),
              ],
            ],
          ),
        ),
        gap,
        GlassStatStrip(
          items: [
            (
              value: toArabicDigits('${snapshot.requests.length}'),
              label: 'طلبات',
            ),
            (
              value: toArabicDigits('${snapshot.paymentsCount}'),
              label: 'دفعات',
            ),
            (
              value: toArabicDigits('${snapshot.receiptsCount}'),
              label: 'إيصالات',
            ),
            (value: formatNumberAr(snapshot.dueNowEgp), label: 'مستحق دلوقتي'),
          ],
        ),
      ],
    );
  }

  /// شهر آخر حركة — شيب الكارت البطل.
  String? _activityMonth(FinanceSnapshot snapshot) {
    final dates =
        snapshot.recentPayments
            .map((p) => p.paidAt)
            .whereType<String>()
            .toList()
          ..sort();
    if (dates.isEmpty) return null;
    final date = DateTime.tryParse(dates.last);
    if (date == null) return null;
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return '${months[date.month - 1]} ${toArabicDigits('${date.year}')}';
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.snapshot, this.month});

  final FinanceSnapshot snapshot;
  final String? month;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    final ratio = snapshot.contractedEgp <= 0
        ? 0.0
        : (snapshot.paidEgp / snapshot.contractedEgp).clamp(0.0, 1.0);
    return GlassHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('إجمالي المتعاقد عليه', style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassLabel)),
              if (month != null) GlassChip(label: month!),
            ],
          ),
          SizedBox(height: s.d(10)),
          // المبالغ الكبيرة بتصغّر بدل ما تعدّي بره الشاشة.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatNumberAr(snapshot.contractedEgp),
                  style: text.pageTitle.copyWith(color: AppColors.primary, fontFamily: AppText.kufi),
                ),
                SizedBox(width: s.d(7)),
                Text('ج.م', style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassGold)),
              ],
            ),
          ),
          SizedBox(height: s.d(20)),
          Row(
            children: [
              _Figure(
                value: formatNumberAr(snapshot.paidEgp),
                label: 'المدفوع',
              ),
              _Figure(
                value: formatNumberAr(snapshot.remainingEgp),
                label: 'المتبقي',
                divider: true,
              ),
              _Figure(
                value: formatNumberAr(snapshot.dueNowEgp),
                label: 'مستحق دلوقتي',
                color: AppColors.glassWarmBright,
                divider: true,
              ),
            ],
          ),
          SizedBox(height: s.d(20)),
          Row(
            children: [
              Expanded(
                child: ThinBar(
                  value: ratio,
                  gradient: const LinearGradient(
                    colors: [AppColors.glassBarStart, AppColors.glassBarEnd],
                  ),
                ),
              ),
              SizedBox(width: s.d(12)),
              Text(percentAr(ratio), style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassWarm)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.label,
    this.color,
    this.divider = false,
  });

  final String value;
  final String label;
  final Color? color;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          border: divider
              ? BorderDirectional(
                  start: BorderSide(
                    color: AppColors.glassLineFaint,
                    width: s.d(1),
                  ),
                )
              : null,
        ),
        padding: EdgeInsetsDirectional.only(top: s.d(4)),
        child: Column(
          children: [
            Text(value, style: text.sectionTitle.copyWith(color: AppColors.primary).copyWith(color: color)),
            SizedBox(height: s.d(4)),
            Text(label, style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassMeta)),
          ],
        ),
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.row});

  final FinanceRequestRow row;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    return InkWell(
      onTap: () => context.push('/request/${row.requestId}'),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: s.d(AppSpace.glassRowPadV),
        ),
        child: Row(
          children: [
            GlassIconSquare(glyph: AppGlyph.svg(_furnitureIcon(row.titleAr))),
            SizedBox(width: s.d(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.titleAr,
                    style: text.cardTitle.copyWith(color: AppColors.glassInk),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    row.orderNumber,
                    style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassFaint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: s.d(12)),
            SizedBox(
              width: s.d(84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatNumberAr(row.totalEgp),
                    style: text.cardTitle.copyWith(color: AppColors.glassInk),
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    row.remainingEgp > 0
                        ? 'متبقي ${formatNumberAr(row.remainingEgp)}'
                        : 'مدفوع بالكامل',
                    style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassFaint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// أيقونة القسم من طقم عمران.
String _furnitureIcon(String title) {
  if (title.contains('مطبخ')) return OmranIcons.kitchen;
  if (title.contains('سفرة') ||
      title.contains('أنتريه') ||
      title.contains('صالون')) {
    return OmranIcons.sofa;
  }
  if (title.contains('سرير') ||
      title.contains('غرفة') ||
      title.contains('دريسنج') ||
      title.contains('دولاب')) {
    return OmranIcons.bed;
  }
  return OmranIcons.chair;
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.row});

  final FinancePaymentRow row;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    final date = formatDateAr(row.paidAt);
    return InkWell(
      onTap: () => context.push('/payment/${row.paymentId}/receipt'),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: s.d(AppSpace.glassRowPadV),
        ),
        child: Row(
          children: [
            const GlassIconSquare(glyph: AppGlyph.lucide(AppGlyphs.download)),
            SizedBox(width: s.d(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.titleAr,
                    style: text.cardTitle.copyWith(color: AppColors.glassInk),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    date.isEmpty
                        ? row.orderNumber
                        : '$date • ${row.orderNumber}',
                    style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassFaint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: s.d(12)),
            SizedBox(
              width: s.d(84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatNumberAr(row.amountEgp),
                    style: text.cardTitle.copyWith(color: AppColors.glassInk).copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                  SizedBox(height: s.d(3)),
                  Text(
                    row.receiptNo == null ? 'إيصال' : 'إيصال ${row.receiptNo}',
                    style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.glassFaint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
