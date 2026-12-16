import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/payment_repository.dart';
import 'quote_document.dart';

// ---------------------------------------------------------------------------
// S2: تأكيد الطلب — modal sheet over S1
// ---------------------------------------------------------------------------

class QuoteConfirmSheet extends ConsumerStatefulWidget {
  const QuoteConfirmSheet({
    super.key,
    required this.snapshot,
    required this.repository,
  });

  final QuoteSnapshot snapshot;
  final PaymentRepository repository;

  @override
  ConsumerState<QuoteConfirmSheet> createState() => _QuoteConfirmSheetState();
}

class _QuoteConfirmSheetState extends ConsumerState<QuoteConfirmSheet> {
  String _method = 'vodafone_cash';
  bool _busy = false;
  String? _error;

  static const _methods = [
    ('vodafone_cash', 'فودافون كاش', 'تحويل فوري من المحفظة', true),
    ('instapay', 'إنستاباي', 'من حسابك البنكي', false),
    ('cash_at_workshop', 'كاش في الورشة', 'بعد المعاينة والاتفاق النهائي', false),
  ];

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.repository.submitOrder(
        versionId: widget.snapshot.offerId,
        method: _method,
      );
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _mapError(e);
        });
      }
    }
  }

  String _mapError(Object e) {
    final msg = e.toString();
    if (msg.contains('offer_expired')) return 'العرض انتهت صلاحيته';
    if (msg.contains('already')) return 'الطلب اتأكد قبل كده';
    if (msg.contains('terms_required')) return 'لازم توافق على الشروط';
    return 'حصلت مشكلة، حاول تاني';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.snapshot;
    final deposit = s.depositEgp ?? 0;
    final total = s.total;
    return Container(
      decoration: const BoxDecoration(
        color: Q.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                color: Q.btnLine,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                onTap: _busy ? null : () => Navigator.of(context).pop(),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Q.sheet,
                    border: Border.all(color: Q.barLine),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.close, size: 14, color: Q.primary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'تأكيد الطلب',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Q.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'هتدفع المقدم دلوقتي عشان نبدأ التنفيذ، والباقي عند التسليم.',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      height: 1.6,
                      color: Q.label,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        quoteNumAr(deposit),
                        style: const TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 33,
                          letterSpacing: -0.5,
                          fontWeight: FontWeight.w700,
                          color: Q.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'ج.م',
                        style: TextStyle(
                          fontFamily: Q.amiri,
                          fontSize: 11,
                          color: Q.label,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'مقدم ${quotePercentAr(s.depositPercent)} من إجمالي '
                    '${quoteMoneyAr(total)}',
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 9,
                      color: Q.label,
                    ),
                  ),
                  if (s.balanceEgp != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'والباقي ${quoteMoneyAr(s.balanceEgp)} عند التسليم',
                      style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 9,
                        color: Q.label,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final (id, title, sub, fastest) in _methods) ...[
              _MethodRow(
                id: id,
                title: title,
                subtitle: sub,
                fastest: fastest,
                selected: _method == id,
                onTap: _busy ? null : () => setState(() => _method = id),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: Material(
                color: _busy ? Q.sheetBorder : Q.primary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _busy ? null : _submit,
                  borderRadius: BorderRadius.circular(14),
                  child: Center(
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Q.btnText,
                            ),
                          )
                        : const Text(
                            'ادفع المقدم وابدأ التنفيذ',
                            style: TextStyle(
                              fontFamily: Q.plex,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Q.btnText,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 9.5,
                  color: Q.fail,
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text.rich(
              TextSpan(
                style: TextStyle(
                  fontFamily: Q.plex,
                  fontSize: 9.5,
                  height: 1.5,
                  color: Q.label,
                ),
                children: [
                  TextSpan(text: 'بالتأكيد أنت موافق على شروط التنفيذ و'),
                  TextSpan(
                    text: 'الاستبدال.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: '\nهيوصلك إيصال الدفع على الواتساب فورًا.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fastest,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool fastest;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? Q.tile : Q.sheet,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? Q.primary : Q.barLine,
          ),
        ),
        child: Row(
          children: [
            // Radio at the leading (right in RTL)
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Q.primary : Q.btnLine,
                  width: selected ? 2 : 1.5,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Q.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Q.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      color: Q.label,
                    ),
                  ),
                ],
              ),
            ),
            if (fastest)
              Container(
                height: 17,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4EEDF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Q.btnLine),
                ),
                child: const Center(
                  child: Text(
                    'الأسرع',
                    style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 8.5,
                      color: Q.gold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
