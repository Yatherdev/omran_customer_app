import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/payment_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';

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
  bool _terms = false;
  bool _busy = false;
  String? _error;

  static const _methods = [
    ('vodafone_cash', 'فودافون كاش', 'تحويل فوري من المحفظة', true),
    ('instapay', 'إنستاباي', 'من حسابك البنكي', false),
    (
      'cash_at_workshop',
      'كاش في الورشة',
      'بعد المعاينة والاتفاق النهائي',
      false,
    ),
  ];

  Future<void> _submit() async {
    if (_busy) return;
    // النسب التلاتة لازم تكون مكتوبة ومجموعها ١٠٠٪ — قبل النداء، مش بعده.
    final s = widget.snapshot;
    if (!s.hasSplit) {
      setState(() => _error = 'العرض لسه مش متقسم دفعات. كلّم الفريق.');
      return;
    }
    if (!_terms) {
      setState(() => _error = 'لازم توافق على الشروط الأول.');
      return;
    }
    if (!s.splitIsValid) {
      final missing = 100 - s.splitTotal;
      setState(
        () => _error = missing > 0
            ? 'النسب لازم تجمع ١٠٠٪، الناقص ${quoteNumAr(missing)}٪. كلّم الفريق.'
            : 'النسب تعدّت ١٠٠٪. كلّم الفريق.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.repository.submitOrder(
        versionId: widget.snapshot.offerId,
        method: _method,
        terms: _terms,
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

  /// رسالة الخطأ من الخريطة المشتركة، فكل كود بيرفع من السيرفر بيطلع برسالته
  /// العربية بدل «حصلت مشكلة».
  String _mapError(Object e) =>
      failureFrom(e, operation: 'submit_order').message;

  @override
  Widget build(BuildContext context) {
    final s = widget.snapshot;
    final deposit = s.depositEgp ?? 0;
    final total = s.total;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
      child: SafeArea(
        top: false,
        // على تليفون صغير وبخط مكبّر الشيت بيطول عن الشاشة، فبيتزحلق
        // بدل ما زرار التأكيد يتقطع.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.quietLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  button: true,
                  label: 'اقفل',
                  child: GestureDetector(
                    onTap: _busy ? null : () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.hairline),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'تأكيد الطلب',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(20),
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'هتدفع الدفعة الأولى دلوقتي عشان نبدأ التنفيذ.',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(11),
                        height: 1.6,
                        color: AppColors.quietText,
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
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: context.sizes.f(33),
                            letterSpacing: -0.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'ج.م',
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: context.sizes.f(11),
                            color: AppColors.quietText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'الدفعة الأولى من ${quoteNumAr(3)} دفعات · من إجمالي '
                      '${quoteMoneyAr(total)}',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(9),
                        color: AppColors.quietText,
                      ),
                    ),
                  ],
                ),
              ),
              if (s.hasSplit) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.cardTop,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: QuotePaymentStages(
                    firstPercent: s.payFirstPercent,
                    firstAmount: s.payFirstEgp ?? deposit,
                    makingPercent: s.payMakingPercent,
                    makingAmount: s.payMakingEgp,
                    deliveryPercent: s.payDeliveryPercent,
                    deliveryAmount: s.payDeliveryEgp,
                    dueNow: 1,
                  ),
                ),
                const SizedBox(height: 12),
              ] else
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
              const SizedBox(height: 6),
              InkWell(
                onTap: _busy ? null : () => setState(() => _terms = !_terms),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _terms
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18,
                        color: _terms
                            ? AppColors.primary
                            : AppColors.quieterText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'أوافق على شروط التنفيذ والاستبدال',
                          style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: context.sizes.f(11.5),
                            color: AppColors.body,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: Material(
                  color: _busy ? AppColors.sheetBorder : AppColors.primary,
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
                                color: AppColors.onDarkSoft,
                              ),
                            )
                          : Text(
                              'ادفع الدفعة الأولى وابدأ التنفيذ',
                              style: TextStyle(
                                fontFamily: 'IBMPlexSansArabic',
                                fontSize: context.sizes.f(17),
                                fontWeight: FontWeight.w700,
                                color: AppColors.onDarkSoft,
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
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(9.5),
                    color: AppColors.deepError,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(9.5),
                    height: 1.5,
                    color: AppColors.quietText,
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
          color: selected ? AppColors.cardTop : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hairline,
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
                  color: selected ? AppColors.primary : AppColors.quietLine,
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
                          color: AppColors.primary,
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
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(15),
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(11),
                      color: AppColors.quietText,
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
                  color: AppColors.fastestChipBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.quietLine),
                ),
                child: Center(
                  child: Text(
                    'الأسرع',
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(8.5),
                      color: AppColors.labelSection,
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
