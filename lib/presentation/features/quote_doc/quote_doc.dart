import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/formatters.dart';
import '../../../data/payment_repository.dart';
import '../../theme/colors.dart' as palette;

/// Quotation-flow palette — bound to the single app palette wherever the hex
/// matches exactly; unmatched values stay local with a note.
abstract final class Q {
  static const page = palette.AppColors.page;
  static const sheet = palette.AppColors.surface;
  static const sheetBorder = Color(0xFFDDD5CA); // not in palette yet
  static const rowLine = Color(0xFFEFE9E0); // not in palette yet
  static const dash = Color(0xFFCFC2B2); // not in palette yet
  static const barLine = palette.AppColors.hairline;
  static const btnLine = Color(0xFFD8CFC3); // not in palette yet
  static const tile = palette.AppColors.cardTop;
  static const btnText = Color(0xFFF6EEE0); // not in palette yet
  static const ink = palette.AppColors.heading;
  static const primary = palette.AppColors.primary;
  static const money = palette.AppColors.body;
  static const label = Color(0xFF7A6B5E); // not in palette yet
  static const gold = palette.AppColors.labelSection;
  static const copper = palette.AppColors.accent;
  static const quiet = Color(0xFF8A7C6F); // not in palette yet
  static const fail = Color(0xFF8C3A2B); // not in palette yet
  static const ok = Color(0xFF3F6B4E); // not in palette yet

  static const amiri = 'Amiri';
  static const plex = 'IBMPlexSansArabic';
}

// ---------------------------------------------------------------------------
// The document itself — pure, stateless, no scrollable. This is the export
// unit AND the on-screen sheet.
// ---------------------------------------------------------------------------

class QuoteDocument extends StatelessWidget {
  const QuoteDocument({super.key, required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    return Container(
      decoration: BoxDecoration(
        color: Q.sheet,
        border: Border.all(color: Q.sheetBorder),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Letterhead(issuerName: s.issuerName),
          const SizedBox(height: 13),
          Container(height: 1, color: Q.primary),
          const SizedBox(height: 15),
          _MetaRow(snapshot: s),
          const SizedBox(height: 15),
          _ClientBlock(snapshot: s),
          const SizedBox(height: 15),
          _ItemsTable(snapshot: s),
          const SizedBox(height: 12),
          Container(height: 1, color: Q.copper),
          const SizedBox(height: 15),
          _TotalRow(total: s.total),
          const SizedBox(height: 17),
          const _Perforation(),
          const SizedBox(height: 13),
          if (s.hasDeposit) _DepositBlock(snapshot: s),
          if ((s.termsAr ?? '').isNotEmpty) ...[
            const SizedBox(height: 13),
            _TermsBlock(text: s.termsAr!),
          ],
        ],
      ),
    );
  }
}

class _Letterhead extends StatelessWidget {
  const _Letterhead({this.issuerName = ''});

  final String issuerName;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/brand/omran-lockup-dark@2x.png',
                height: 34,
                fit: BoxFit.contain,
              ),
              if (issuerName.isNotEmpty)
                Text(
                  issuerName,
                  style: const TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 9,
                    color: Q.label,
                  ),
                ),
            ],
          ),
        ),
        const Text(
          'عرض سعر',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.6,
            letterSpacing: 2.4,
            color: Q.label,
          ),
        ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final date = snapshot.issuedAt == null
        ? '—'
        : formatDateAr(snapshot.issuedAt!.toIso8601String());
    final valid = snapshot.validUntil == null
        ? '—'
        : formatDateAr(snapshot.validUntil);
    // One line, three values: offer number, date, valid-until (spec 5c.3).
    return Row(
      children: [
        Expanded(
          child: Text(snapshot.orderNumber.isNotEmpty ? snapshot.orderNumber : snapshot.offerNumber,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 8.4,
                color: Q.label,
              )),
        ),
        Expanded(
          child: Text(date,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 8.4,
                color: Q.label,
              )),
        ),
        Expanded(
          child: Text(valid,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 8.4,
                color: Q.label,
              )),
        ),
      ],
    );
  }
}

class _ClientBlock extends StatelessWidget {
  const _ClientBlock({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'السيد',
          style: TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.4,
            letterSpacing: 1.3,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          snapshot.clientName.isEmpty ? '—' : snapshot.clientName,
          style: const TextStyle(
            fontFamily: Q.amiri,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Q.ink,
          ),
        ),
        const SizedBox(height: 2),
        Directionality(
          textDirection: ui.TextDirection.ltr,
          child: Text(
            snapshot.clientPhone,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 8.4,
              color: Q.label,
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemsTable extends StatelessWidget {
  const _ItemsTable({required this.snapshot});

  final QuoteSnapshot snapshot;

  static String _money(num v) =>
      '${NumberFormat('#,##0', 'en').format(v)} ج.م';

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    // One shared grid for header/items/subtotals/total:
    // 1fr / 46 / 88 — the money column never wraps.
    return Column(
      children: [
        // Header
        _grid(
          children: const [
            _GridCell(Text('البند', style: _headStyle), flex: 1),
            _GridCell(Text('الكمية', style: _headStyle, textAlign: TextAlign.center), flex: 0, width: 46),
            _GridCell(Text('الإجمالي', style: _headStyle), flex: 0, width: 88),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 7),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Divider(height: 1, color: Q.primary),
          ),
        ),
        if (s.hasLineItems)
          for (var i = 0; i < s.items.length; i++)
            _ItemRow(
              item: s.items[i],
              last: i == s.items.length - 1,
              money: _money,
            ),
        if (!s.hasLineItems)
          _ItemRow.fallback(total: s.total, money: _money),
        // Subtotals
        _SubRow(label: 'الإجمالي قبل الإضافات', value: s.subtotal, money: _money),
        if (s.transport > 0)
          _SubRow(label: 'النقل', value: s.transport, money: _money),
        if (s.installation > 0)
          _SubRow(label: 'التركيب', value: s.installation, money: _money),
      ],
    );
  }

  Widget _grid({required List<Widget> children}) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

const _headStyle = TextStyle(
  fontFamily: Q.plex,
  fontSize: 6.4,
  letterSpacing: 1.4,
  color: Q.label,
);

class _GridCell extends StatelessWidget {
  const _GridCell(this.child, {this.flex = 0, this.width});

  final Widget child;
  final int flex;
  final double? width;

  @override
  Widget build(BuildContext context) {
    if (width != null) return SizedBox(width: width, child: child);
    return Expanded(flex: flex, child: child);
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.last, required this.money})
      : isFallback = false,
        fallbackTotal = 0;

  const _ItemRow.fallback(
      {required double total, required this.money})
      : item = null,
        last = true,
        isFallback = true,
        fallbackTotal = total;

  final QuoteDocItem? item;
  final bool last;
  final bool isFallback;
  final double fallbackTotal;
  final String Function(num) money;

  @override
  Widget build(BuildContext context) {
    final it = item ??
        const QuoteDocItem(title: '', spec: '', quantity: 0, lineTotal: 0);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Q.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name + spec + thumbnail zone
          Expanded(
            flex: 1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFallback ? 'عرض السعر' : it.title,
                        style: const TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 11,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: Q.ink,
                        ),
                      ),
                      if (!isFallback && it.spec.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            it.spec,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: Q.plex,
                              fontSize: 7.4,
                              color: Q.label,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // 27x27 thumb placeholder with line icon
                Container(
                  width: 27,
                  height: 27,
                  color: Q.tile,
                  child: const Icon(
                    Icons.crop_original_outlined,
                    size: 14,
                    color: Q.label,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              isFallback ? '—' : '${it.quantity}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: Q.amiri,
                fontSize: 10.4,
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
          ),
          SizedBox(
            width: 88,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                money(isFallback ? fallbackTotal : it.lineTotal),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 10.4,
                  fontWeight: FontWeight.w700,
                  color: Q.money,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubRow extends StatelessWidget {
  const _SubRow({
    required this.label,
    required this.value,
    required this.money,
  });

  final String label;
  final double value;
  final String Function(num) money;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 8.8,
                  color: Q.label,
                ),
              ),
            ),
          ),
          const SizedBox(width: 46),
          SizedBox(
            width: 88,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                money(value),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 10.4,
                  fontWeight: FontWeight.w700,
                  color: Q.money,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: const Text(
              'الإجمالي',
              style: TextStyle(
                fontFamily: Q.amiri,
                fontSize: 11.4,
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 46),
        Directionality(
          textDirection: ui.TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'ج.م',
                style: TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 9.6,
                  color: Q.label,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                NumberFormat('#,##0', 'en').format(total),
                style: const TextStyle(
                  fontFamily: Q.amiri,
                  fontSize: 28,
                  letterSpacing: -1,
                  fontWeight: FontWeight.w700,
                  color: Q.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 1,
      child: CustomPaint(painter: _DashPainter()),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Q.dash
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0.5),
        Offset(math.min(x + 2, size.width), 0.5),
        paint,
      );
      x += 7; // dash 2, gap 5
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DepositBlock extends StatelessWidget {
  const _DepositBlock({required this.snapshot});

  final QuoteSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    String money(num v) =>
        '${NumberFormat('#,##0', 'en').format(v)} ج.م';
    return Row(
      children: [
        Expanded(
          child: _DepositCell(
            label: 'مقدم ${s.depositPercent}% عند التأكيد',
            value: money(s.depositEgp!),
            loud: true,
          ),
        ),
        Expanded(
          child: _DepositCell(
            label: 'الباقي عند التسليم',
            value: money(s.balanceEgp ?? 0),
            loud: false,
          ),
        ),
      ],
    );
  }
}

class _DepositCell extends StatelessWidget {
  const _DepositCell({
    required this.label,
    required this.value,
    required this.loud,
  });

  final String label;
  final String value;
  final bool loud;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 6.4,
            letterSpacing: 1.2,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: Q.amiri,
            fontSize: 14.2,
            fontWeight: FontWeight.w700,
            color: loud ? Q.ink : Q.label,
          ),
        ),
      ],
    );
  }
}

class _TermsBlock extends StatelessWidget {
  const _TermsBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, color: Q.rowLine),
        const SizedBox(height: 9),
        Text(
          text,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 7.2,
            height: 1.9,
            color: Q.quiet,
          ),
        ),
      ],
    );
  }
}

