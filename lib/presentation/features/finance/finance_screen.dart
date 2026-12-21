import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/kit/app_glyphs.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../data/finance_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/feedback.dart';
import '../glass/glass_kit.dart';
import '../../../widgets/dashed_border.dart';
import '../../../widgets/paid_progress_bar.dart';
import '../../../widgets/omran_back_button.dart';

/// حسابي المالي: إجمالي المتعاقد عليه، طلباتي، آخر المدفوعات.
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeProvider);
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 56,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: const Text('حسابي المالي'),
        centerTitle: true,
      ),
      body: AppRefresh(
        onRefresh: () => refreshAll(ref, [financeProvider]),
        child: async.when(
          loading: () => const AppLoadingBar(),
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
    final text = AppText.of(context);
    final pad = s.d(AppSpace.glassPadH);
    final paidPct = snapshot.contractedEgp <= 0
        ? 0
        : ((snapshot.paidEgp / snapshot.contractedEgp) * 100).round();
    final due = snapshot.firstDue;
    final orders = snapshot.requests.take(2).toList(growable: false);
    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(pad, s.d(8), pad, s.d(24)),
      children: [
        // الكارت الكبير: المتبقي، الشريط، ومدفوع/إجمالي الطلب.
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'المتبقي',
                textAlign: TextAlign.start,
                style: text.caption.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 2),
              Text(
                formatEgp(snapshot.remainingEgp),
                textAlign: TextAlign.start,
                style: text.pageTitle.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: 10),
              PaidProgressBar(paidPct: paidPct),
              const Divider(height: 1, color: AppColors.hairline),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Figure(
                      label: 'مدفوع',
                      value: formatEgp(snapshot.paidEgp),
                      align: CrossAxisAlignment.start,
                    ),
                  ),
                  Expanded(
                    child: _Figure(
                      label: 'إجمالي الطلب',
                      value: formatEgp(snapshot.contractedEgp),
                      align: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // البلوك الكريمي: اللي مستحق دلوقتي ويفتح شاشة الدفعات.
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: due == null
                      ? null
                      : () => context.push(
                            '/request/${due.requestId}/payments',
                          ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: AppColors.warmBg,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'مستحق دلوقتي',
                          style: text.caption.copyWith(color: AppColors.warm),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          formatEgp(snapshot.dueNowEgp),
                          style: text.cardTitle
                              .copyWith(color: AppColors.heading),
                        ),
                        const Spacer(),
                        if (due != null)
                          const Icon(Icons.chevron_left,
                              size: 18, color: AppColors.warm),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: s.d(14)),
        // شبكة ٢×٢: كل كارت لشاشته.
        Row(
          children: [
            Expanded(
              child: _ShortcutCard(
                icon: const AppGlyph.svg(OmranIcons.list)
                    .build(size: 20, color: AppColors.warm),
                title: 'الدفعات',
                subtitle: 'جدول دفعاتك',
                // جدول الدفعات بيتفتح دايمًا لو فيه طلب؛ «ادفع» بس هو اللي
                // بيقف لما مفيش مستحق.
                onTap: due != null
                    ? () => context.push(
                          '/request/${due.requestId}/payments',
                        )
                    : snapshot.requests.isEmpty
                        ? null
                        : () => context.push(
                              '/request/${snapshot.requests.first.requestId}/payments',
                            ),
              ),
            ),
            SizedBox(width: s.d(11)),
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.credit_card,
                    size: 20, color: AppColors.warm),
                title: 'ادفع',
                subtitle: 'ارفع إثبات الدفع',
                onTap: due == null
                    ? null
                    : () => context.push('/pay/${due.requestId}/proof'),
              ),
            ),
          ],
        ),
        SizedBox(height: s.d(11)),
        Row(
          children: [
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.verified_user_outlined,
                    size: 20, color: AppColors.warm),
                title: 'الضمان',
                subtitle: 'شروط الضمان',
                onTap: () => context.push('/account/warranties'),
              ),
            ),
            SizedBox(width: s.d(11)),
            Expanded(
              child: _ShortcutCard(
                icon: const Icon(Icons.receipt_long_outlined,
                    size: 20, color: AppColors.warm),
                title: 'الإيصالات',
                subtitle: 'حمّل إيصالاتك',
                onTap: () => context.push('/account/receipts'),
              ),
            ),
          ],
        ),
        SizedBox(height: s.d(18)),
        _SectionLine(
          title: 'طلباتي',
          trailing: TextButton(
            onPressed: () => context.go('/requests'),
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'عرض الكل',
              style: text.caption.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        SizedBox(height: s.d(10)),
        for (final row in orders) ...[
          _OrderCard(row: row),
          SizedBox(height: s.d(10)),
        ],
        SizedBox(height: s.d(8)),
        const _SectionLine(title: 'آخر المدفوعات'),
        SizedBox(height: s.d(10)),
        if (snapshot.recentPayments.isEmpty)
          const _EmptyPayments()
        else
          GlassCard(
            child: Column(
              children: [
                for (var i = 0; i < snapshot.recentPayments.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1, thickness: 1, color: AppColors.glassLine),
                  _PaymentRow(row: snapshot.recentPayments[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// رقم بعنوانه: عنوان صغير فوق ومبلغ تحته.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    required this.align,
  });

  final String label;
  final String value;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: 2),
        Text(value, style: text.cardTitle.copyWith(color: AppColors.heading)),
      ],
    );
  }
}

/// عنوان سكشن بخط رفيع على الشمال.
class _SectionLine extends StatelessWidget {
  const _SectionLine({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Divider(height: 1, color: AppColors.hairline)),
        if (trailing != null) ...[const SizedBox(width: 6), trailing!],
      ],
    );
  }
}

/// كارت اختصار: أيقونة في مربع + عنوان + سطر شرح.
class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    // الكارت المقفول: الخط باهت بس — الخلفية والإطار زي ما هما.
    final active = onTap != null;
    final titleColor = active ? AppColors.heading : AppColors.disabledText;
    final subtitleColor = active ? AppColors.muted : AppColors.disabledText;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.thumb),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Center(child: icon),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.cardTitle.copyWith(color: titleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: text.caption.copyWith(color: subtitleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// كارت الطلب: أيقونة، اسم الشغل، رقم الطلب، وشيب لو عليه دفعة مستحقة.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.row});

  final FinanceRequestRow row;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/request/${row.requestId}'),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.sheetBorder),
          ),
          child: Row(
            children: [
              GlassIconSquare(
                glyph: AppGlyph.svg(_roomIcon(row)),
                size: 38,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.titleAr,
                      style: text.cardTitle.copyWith(color: AppColors.heading),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.orderNumber,
                      style: text.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (row.dueNowCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warmBg,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Text(
                    'مستحق عليك',
                    style: text.caption.copyWith(color: AppColors.warm),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _roomIcon(FinanceRequestRow row) => row.roomsCount > 0
      ? OmranIcons.bed
      : OmranIcons.chair;
}

/// مفيش مدفوعات لسه: بلوك بإطار متقطع.
class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const DashedBorderPainter(
        color: AppColors.oak400,
        radius: 16,
        strokeWidth: 1.2,
        dash: 5,
        gap: 4,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Text(
          'لسه مفيش دفعات — أول إثبات دفع هيظهر هنا.',
          textAlign: TextAlign.center,
          style:
              AppText.of(context).caption.copyWith(color: AppColors.quietText),
        ),
      ),
    );
  }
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
