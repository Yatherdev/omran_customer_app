import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/payment_repository.dart';
import 'quote_doc.dart';

// ---------------------------------------------------------------------------
// Pinned action bar
// ---------------------------------------------------------------------------

class QuoteActionBar extends StatelessWidget {
  const QuoteActionBar({
    super.key,
    required this.snapshot,
    required this.busy,
    required this.onConfirm,
    required this.onDownload,
    required this.onRequestVerification,
    required this.verificationPending,
  });

  final QuoteSnapshot snapshot;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDownload;
  final VoidCallback onRequestVerification;
  final bool verificationPending;

  @override
  Widget build(BuildContext context) {
    final total = NumberFormat('#,##0', 'en').format(snapshot.total);
    final canConfirm =
        snapshot.versionStatus == 'sent' && !snapshot.expired;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: Q.page,
        border: Border(top: BorderSide(color: Q.barLine)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'الإجمالي',
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 8.6,
                    letterSpacing: 1.2,
                    color: Q.label,
                  ),
                ),
                Text(
                  '$total ج.م',
                  style: const TextStyle(
                    fontFamily: Q.amiri,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Q.primary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            _BarButton(
              label: 'تحميل',
              filled: false,
              icon: Icons.download,
              iconColor: Q.primary,
              onTap: onDownload,
            ),
            const SizedBox(width: 8),
            _BarButton(
              label: verificationPending ? 'مستني المراجعة' : 'طلب تحقق نهائي',
              filled: false,
              icon: Icons.fact_check_outlined,
              iconColor: Q.primary,
              enabled: canConfirm && !busy && !verificationPending,
              onTap: onRequestVerification,
            ),
            const SizedBox(width: 8),
            _BarButton(
              label: 'تأكيد الطلب',
              filled: true,
              icon: Icons.verified,
              iconColor: Q.btnText,
              enabled: canConfirm && !busy,
              onTap: onConfirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.enabled = true,
    this.icon,
    this.iconColor,
  });

  final String label;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: filled
            ? (enabled ? Q.primary : Q.sheetBorder)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: filled ? null : Border.all(color: Q.btnLine),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: filled ? 16 : 15,
                      color: iconColor ??
                          (filled ? Q.btnText : Q.primary)),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: Q.plex,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: filled
                        ? (enabled ? Q.btnText : Q.quiet)
                        : Q.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

