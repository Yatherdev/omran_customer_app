import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/error_log.dart';
import '../../../data/chat_repository.dart';
import '../../../data/payment_repository.dart';
import 'quote_document.dart';
import 'quote_shared.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_failure.dart';
import '../../../core/formatters.dart';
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

  /// أخطاء الشيت نفسه بتتخزن ككود وبتتحوّل لنص وقت الرسم، عشان تتكتب
  /// بلغة العميل زي أي نص تاني. رسايل الريبو لسه نصوص جاهزة (مرحلة الأخطاء).
  _LocalError? _localError;
  int _missingPercent = 0;

  /// الزرار مقفول لحد ما العميل يوافق على الشروط.
  bool get _canPay => _terms && !_busy;

  /// نص الشروط زي ما جه من الداتابيز: الإنجليزي لو الورشة كتبته، وإلا
  /// العربي (`quote_terms_ar`) زي ما هو.
  String get _termsText {
    final formats = AppFormats.of(AppLocalizations.of(context).localeName);
    return (widget.snapshot.termsFor(isArabic: formats.isArabic) ?? '').trim();
  }

  /// طرق الدفع: المعرّف بس هو اللي بيتبعت، والاسم والوصف من الـARB.
  static const _methods = <({String id, bool fastest})>[
    (id: 'vodafone_cash', fastest: true),
    (id: 'instapay', fastest: false),
    (id: 'cash_at_workshop', fastest: false),
  ];

  Future<void> _submit() async {
    if (_busy) return;
    // النسب التلاتة لازم تكون مكتوبة ومجموعها ١٠٠٪ — قبل النداء، مش بعده.
    final s = widget.snapshot;
    if (!s.hasSplit) {
      setState(() => _localError = _LocalError.notSplit);
      return;
    }
    if (!_terms) {
      setState(() => _localError = _LocalError.terms);
      return;
    }
    if (!s.splitIsValid) {
      final missing = 100 - s.splitTotal;
      setState(() {
        _missingPercent = missing;
        _localError =
            missing > 0 ? _LocalError.splitUnder : _LocalError.splitOver;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _localError = null;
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
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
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
                  label: l10n.closeSheet,
                  child: GestureDetector(
                    onTap: _busy ? null : () => Navigator.of(context).pop(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.hairline),
                        borderRadius: BorderRadius.circular(AppRadius.iconSquare),
                      ),
                      child: const Icon(
                        Icons.close,
                        size: AppIconSize.sm,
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
                      l10n.confirmTheRequest,
                      style: AppText.of(
                        context,
                      ).sectionTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    Text(
                      l10n.payFirstToStart,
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
                          quoteNum(f, deposit),
                          maxLines: 1,
                          softWrap: false,
                          // نفس خط الأرقام اللي في باقي التطبيق.
                          style: AppText.of(
                            context,
                          ).pageTitle.copyWith(color: AppColors.primary),
                        ),
                        const SizedBox(width: AppSpace.s5),
                        Text(
                          l10n.currencyEgpShort,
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
                      l10n.countFirstOfThree(3, quoteMoney(f, total), f),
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
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                  decoration: BoxDecoration(
                    color: AppColors.cardTop,
                    borderRadius: BorderRadius.circular(AppRadius.banner),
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
              for (final method in _methods) ...[
                // الاسم والوصف بلغة العميل؛ المعرّف هو اللي بيتبعت للسيرفر.
                _MethodRow(
                  id: method.id,
                  title: switch (method.id) {
                    'vodafone_cash' => l10n.payVodafoneCash,
                    'instapay' => l10n.payInstapay,
                    _ => l10n.payCashWorkshop,
                  },
                  subtitle: switch (method.id) {
                    'vodafone_cash' => l10n.payVodafoneCashNote,
                    'instapay' => l10n.payInstapayNote,
                    _ => l10n.payCashWorkshopNote,
                  },
                  fastest: method.fastest,
                  selected: _method == method.id,
                  onTap:
                      _busy ? null : () => setState(() => _method = method.id),
                ),
                const SizedBox(height: AppSpace.s8),
              ],
              const SizedBox(height: AppSpace.s6),
              InkWell(
                onTap: _busy ? null : () => setState(() => _terms = !_terms),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                  child: Row(
                    children: [
                      Icon(
                        _terms
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: AppIconSize.base,
                        color: _terms
                            ? AppColors.primary
                            : AppColors.quieterText,
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: Text(
                          l10n.agreeToTerms,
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
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                      child: Text(
                        l10n.termsAndConditions,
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
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: InkWell(
                    onTap: canPay ? _submit : null,
                    borderRadius: BorderRadius.circular(AppRadius.control),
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
                              l10n.payFirstAndStart,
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
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.hasSplit
                            ? l10n.errSplitWrongBlock
                            : l10n.errSplitMissingBlock,
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.heading),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: _teamBusy ? null : _openTeamChat,
                          icon: const Icon(Icons.chat_bubble_outline, size: AppIconSize.md),
                          label: Text(
                            l10n.talkToTeamInChat,
                            style: AppText.of(
                              context,
                            ).caption.copyWith(color: AppColors.primary),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null || _localError != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(
                  _error ??
                      switch (_localError!) {
                        _LocalError.notSplit => l10n.errQuoteNotSplit,
                        _LocalError.terms => l10n.errAcceptTermsFirst,
                        _LocalError.splitUnder =>
                          l10n.errSplitUnder('${_missingPercent}'),
                        _LocalError.splitOver => l10n.errSplitOver,
                      },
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
                    TextSpan(text: l10n.confirmTermsPrefix),
                    TextSpan(
                      text: l10n.confirmTermsBold,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: l10n.confirmTermsSuffix),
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

/// أخطاء الشيت اللي من عندنا (مش من الريبو): بتتحوّل لنص وقت الرسم.
enum _LocalError { notSplit, terms, splitUnder, splitOver }
