// مكوّنات مشتركة لشاشات عرض السعر: الكروت، الصفوف، الشرائح، الأزرار،
// شريط الملاحظة، والخطوات المرقّمة.
//
// الأرقام والتواريخ والختم مش هنا: التطبيق عنده مصدر واحد ليهم في
// quote_document.dart (quoteNumAr / quoteMoneyAr / quotePercentAr /
// quoteDateFromIsoAr / quoteOfferNoAr / QuoteStamp)، والشاشات بتستعملهم
// زي ما هما. مفيش تنسيق أرقام بيتكتب مرتين.
import 'package:flutter/material.dart';

import 'quote_document.dart';
import 'quote_palette.dart';

// ---------------------------------------------------------------------------
// الكروت والصفوف
// ---------------------------------------------------------------------------

/// كارت أبيض بحواف مستديرة على أرضية الصفحة.
class QuoteCard extends StatelessWidget {
  const QuoteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 14, 14, 14),
    this.margin,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: Q.sheet,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Q.sheetBorder),
      ),
      child: child,
    );
  }
}

/// صف «عنوان / قيمة» — العنوان على اليمين والقيمة على الشمال.
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueWeight = FontWeight.w700,
    this.divider = false,
    this.labelSize = 11,
    this.valueSize = 11.5,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final FontWeight valueWeight;
  final bool divider;
  final double labelSize;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (divider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 9),
            child: Divider(height: 1, thickness: 1, color: Q.rowLine),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: labelSize,
                  color: Q.label,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              value,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: valueSize,
                fontWeight: valueWeight,
                color: valueColor ?? Q.ink,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// عنوان صغير فوق مبلغ كبير.
class QuoteAmountBlock extends StatelessWidget {
  const QuoteAmountBlock({
    super.key,
    required this.label,
    required this.amount,
    this.currencySize = 10,
    this.amountSize = 26,
    this.color = Q.primary,
  });

  final String label;
  final num? amount;
  final double currencySize;
  final double amountSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 10,
            color: Q.label,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              quoteNumAr(amount),
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: amountSize,
                fontWeight: FontWeight.w700,
                height: 1.1,
                color: color,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'ج.م',
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: currencySize,
                color: Q.label,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// الشرائح
// ---------------------------------------------------------------------------

enum QuoteChipTone { ok, muted, warn, outline }

class QuoteChip extends StatelessWidget {
  const QuoteChip({
    super.key,
    required this.label,
    this.tone = QuoteChipTone.outline,
    this.dot = false,
  });

  final String label;
  final QuoteChipTone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case QuoteChipTone.ok:
        bg = const Color(0xFFE8EFE8);
        fg = Q.ok;
        border = const Color(0xFFCFE0D3);
      case QuoteChipTone.muted:
        bg = Q.tile;
        fg = Q.quiet;
        border = Q.barLine;
      case QuoteChipTone.warn:
        bg = const Color(0xFFF7EDDA);
        fg = const Color(0xFF8A5A12);
        border = const Color(0xFFE9D6B8);
      case QuoteChipTone.outline:
        bg = Colors.transparent;
        fg = Q.label;
        border = Q.btnLine;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: Q.plex,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الأزرار
// ---------------------------------------------------------------------------

class QuotePrimaryButton extends StatelessWidget {
  const QuotePrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: Material(
        color: enabled ? Q.primary : Q.tile,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(13),
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Q.btnText,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: enabled ? Q.btnText : Q.quiet,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class QuoteGhostButton extends StatelessWidget {
  const QuoteGhostButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: Q.plex,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Q.copper,
            ),
          ),
        ),
      ),
    );
  }
}

/// لينك نصّي صغير جوه كارت أو تحت زرار.
class QuoteTextLink extends StatelessWidget {
  const QuoteTextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: Q.plex,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Q.copper,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريط الملاحظة والخطوات
// ---------------------------------------------------------------------------

/// شريط ملاحظة صغير (صلاحية العرض، تنبيه، إلخ).
class QuoteNoteBar extends StatelessWidget {
  const QuoteNoteBar({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7EDDA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            icon ?? Icons.schedule,
            size: 15,
            color: const Color(0xFF8A5A12),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: Q.plex,
                fontSize: 10.5,
                height: 1.6,
                color: Color(0xFF8A5A12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// خطوات مرقّمة — «اللي هيحصل بعد كده».
class QuoteSteps extends StatelessWidget {
  const QuoteSteps({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(
                    color: Q.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      quoteNumAr(i + 1),
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Q.btnText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      items[i],
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11.5,
                        height: 1.6,
                        color: Q.money,
                      ),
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

// ---------------------------------------------------------------------------
// حالات التحميل والخطأ
// ---------------------------------------------------------------------------

class QuoteLoading extends StatelessWidget {
  const QuoteLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(40),
        child: CircularProgressIndicator(strokeWidth: 2, color: Q.primary),
      ),
    );
  }
}

class QuoteErrorView extends StatelessWidget {
  const QuoteErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'مش قادرين نحمّل العرض دلوقتي',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Q.plex,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Q.ink,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: onRetry, child: const Text('حاول تاني')),
          ],
        ),
      ),
    );
  }
}
