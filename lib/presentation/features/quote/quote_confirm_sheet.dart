import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/error_log.dart';
import '../../../data/chat_repository.dart';
import '../../../data/payment_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';

part 'quote_confirm_widgets.dart';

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
  bool _teamBusy = false;
  String? _error;

  /// الزرار مقفول لحد ما العميل يوافق على الشروط.
  bool get _canPay => _terms && !_busy;

  /// نص الشروط زي ما جه من الداتابيز (`quote_terms_ar`).
  String get _termsText => (widget.snapshot.termsAr ?? '').trim();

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

  /// «كلّم الفريق» كانت كلام من غير زرار. دلوقتي بتفتح محادثة الطلب نفسها،
  /// فالعميل عنده طريق حقيقي يطلب بيه تقسيم الدفعات.
  Future<void> _openTeamChat() async {
    if (_teamBusy) return;
    setState(() => _teamBusy = true);
    final router = GoRouter.of(context);
    try {
      final id = await ref
          .read(chatRepositoryProvider)
          .openRequestChat(widget.snapshot.requestId);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (id.isNotEmpty) router.push('/chat/$id');
    } catch (e) {
      logError('quote_confirm_sheet._openTeamChat', e);
      if (!mounted) return;
      setState(() {
        _teamBusy = false;
        _error = failureFrom(e, operation: 'open_request_chat').message;
      });
    }
  }

  /// شيت الشروط: نص `quote_terms_ar` من الداتابيز. لو النص فاضي مفيش لينك
  /// أصلاً، فما بيفتحش صفحة فاضية.
  void _openTerms() {
    if (_termsText.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TermsSheet(text: _termsText),
    );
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
    // العرض من غير تقسيم دفعات مش قابل للاعتماد: بنقولها قبل ما يدوس،
    // وبنعطيه طريق يطلب بيه التقسيم بدل ما يقف على رسالة.
    final splitMissing = !s.hasSplit || !s.splitIsValid;
    final canPay = _canPay && !splitMissing;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      // الحشو السفلي بيزيد بمقدار شريط التنقل، فالنصوص تحت الزرار ما
      // بتتقصش وراه.
      padding: EdgeInsetsDirectional.fromSTEB(
        20,
        0,
        20,
        26 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        // على تليفون صغير وبخط مكبّر الشيت بيطول عن الشاشة، فبيتزحلق
        // بدل ما زرار التأكيد يتقطع.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpace.s10),
              Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.quietLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: AppSpace.s16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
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
              const SizedBox(height: AppSpace.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تأكيد الطلب',
                      style: AppText.of(
                        context,
                      ).sectionTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    Text(
                      'هتدفع الدفعة الأولى دلوقتي عشان نبدأ التنفيذ.',
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.quietText),
                    ),
                    const SizedBox(height: 22),
                    // كتلة واحدة على اليمين: الرقم ووحدته في سطر واحد،
                    // وبخط الأرقام الواضح اللي التطبيق بيستخدمه.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          quoteNumAr(deposit),
                          maxLines: 1,
                          softWrap: false,
                          // نفس خط الأرقام اللي في باقي التطبيق.
                          style: AppText.of(
                            context,
                          ).pageTitle.copyWith(color: AppColors.primary),
                        ),
                        const SizedBox(width: AppSpace.s5),
                        Text(
                          'ج.م',
                          maxLines: 1,
                          softWrap: false,
                          // الوحدة بحجم مقروء، مش لازقة صغيرة.
                          style: AppText.of(
                            context,
                          ).sectionTitle.copyWith(color: AppColors.quietText),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s6),
                    Text(
                      'الدفعة الأولى من ${quoteNumAr(3)} دفعات · من إجمالي '
                      '${quoteMoneyAr(total)}',
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.quietText),
                    ),
                  ],
                ),
              ),
              if (s.hasSplit) ...[
                const SizedBox(height: AppSpace.s14),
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
                const SizedBox(height: AppSpace.s12),
              ] else
                const SizedBox(height: AppSpace.s16),
              for (final (id, title, sub, fastest) in _methods) ...[
                _MethodRow(
                  id: id,
                  title: title,
                  subtitle: sub,
                  fastest: fastest,
                  selected: _method == id,
                  onTap: _busy ? null : () => setState(() => _method = id),
                ),
                const SizedBox(height: AppSpace.s8),
              ],
              const SizedBox(height: AppSpace.s6),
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
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(
                          'أوافق على شروط التنفيذ والاستبدال',
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.body),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_termsText.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: InkWell(
                    onTap: _busy ? null : _openTerms,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        'الشروط والأحكام',
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpace.s6),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: Material(
                  color: canPay ? AppColors.primary : AppColors.sheetBorder,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: canPay ? _submit : null,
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
                              style: AppText.of(context).sectionTitle.copyWith(
                                color: canPay
                                    ? AppColors.onDarkSoft
                                    : AppColors.quietText,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (splitMissing) ...[
                const SizedBox(height: AppSpace.s10),
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: AppColors.warmBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.hasSplit
                            ? 'نسب الدفعات في العرض مش مظبوطة، فمش هينفع نبدأ التنفيذ قبل ما الورشة تظبطها.'
                            : 'العرض لسه مش متقسم دفعات، فمش هينفع نبدأ التنفيذ قبل ما الورشة تكتب نسب الدفعات.',
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.heading),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: _teamBusy ? null : _openTeamChat,
                          icon: const Icon(Icons.chat_bubble_outline, size: 16),
                          label: Text(
                            'كلّم الفريق في المحادثة',
                            style: AppText.of(
                              context,
                            ).caption.copyWith(color: AppColors.primary),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.deepError),
                ),
              ],
              const SizedBox(height: AppSpace.s10),
              Text.rich(
                TextSpan(
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.quietText),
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

