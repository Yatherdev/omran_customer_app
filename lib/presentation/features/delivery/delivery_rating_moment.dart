// دايلوج التسليم والتقييم: بيظهر أول ما العميل يفتح التطبيق بعد ما الموظف
// يسجل تسليم الطلب، ومرة تانية لو ضغط «بعدين» ولسه ما قيّمش — وبعدها يقف.
//
// مش AlertDialog: ده «لحظة» — شيت طالع من تحت بحركة، علامة صح بتكبر،
// والنجوم بتظهر واحدة ورا التانية. والتقييم بيتحفظ في deliveries.rating،
// وهو مسار التقييم الوحيد في التطبيق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../data/delivery_repository.dart';
import '../../../widgets/app_field.dart';

/// بيعرض الدايلوج ويرجّع true لو العميل قيّم.
Future<bool> showDeliveryRatingMoment(
  BuildContext context, {
  required PendingDeliveryRating pending,
}) async {
  final rated = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: AppLocalizations.of(context).rateDelivery,
    barrierColor: AppColors.scrim.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (context, animation, _, __) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: DeliveryRatingMoment(pending: pending),
          ),
        ),
      );
    },
  );
  return rated ?? false;
}

class DeliveryRatingMoment extends ConsumerStatefulWidget {
  const DeliveryRatingMoment({super.key, required this.pending});

  final PendingDeliveryRating pending;

  @override
  ConsumerState<DeliveryRatingMoment> createState() =>
      _DeliveryRatingMomentState();
}

class _DeliveryRatingMomentState extends ConsumerState<DeliveryRatingMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  )..forward();

  int _rating = 0;
  final _comment = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _c.dispose();
    _comment.dispose();
    super.dispose();
  }

  static String _labelFor(AppLocalizations l10n, int rating) =>
      switch (rating) {
        1 => l10n.ratingBad,
        2 => l10n.ratingFair,
        3 => l10n.ratingGood,
        4 => l10n.ratingVeryGood,
        5 => l10n.ratingExcellent,
        _ => '',
      };

  Future<void> _submit() async {
    if (_rating == 0 || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(deliveryRepositoryProvider).submitDelivery(
            requestId: widget.pending.requestId,
            rating: _rating,
            review: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context).ratingSaveFailed)),
      );
    }
  }

  /// عنصر بيدخل بتأخير بسيط: العلامة الأول، وبعدها النص، وبعدها النجوم.
  Widget _staggered(Widget child, {required double from, double to = 1}) {
    final anim = CurvedAnimation(
      parent: _c,
      curve: Interval(from, to, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final delivered = widget.pending.deliveredAtIso.isEmpty
        ? ''
        : formatDateAr(widget.pending.deliveredAtIso);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        0,
        AppSpace.screenPadding,
        AppSpace.screenPadding + MediaQuery.paddingOf(context).bottom,
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.surface, AppColors.cardTop],
            ),
            borderRadius: BorderRadius.circular(AppRadius.card + 8),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadow.sheet,
          ),
          padding: const EdgeInsets.fromLTRB(
              AppSpace.s18, AppSpace.s16, AppSpace.s18, AppSpace.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // العلامة: دايرة بتكبر بارتداد خفيف.
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: _c,
                  curve: const Interval(0, 0.55, curve: Curves.easeOutBack),
                ),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.accent],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.30),
                        blurRadius: 20,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 38, color: AppColors.surface),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              _staggered(
                Text(
                  AppLocalizations.of(context).deliveredTitle,
                  style: text.pageTitle.copyWith(color: AppColors.heading),
                  textAlign: TextAlign.center,
                ),
                from: 0.15,
                to: 0.75,
              ),
              const SizedBox(height: AppSpace.s6),
              _staggered(
                Text(
                  delivered.isEmpty
                      ? AppLocalizations.of(context).deliveredBody
                      : AppLocalizations.of(context)
                          .deliveredBodyOn(delivered),
                  style: text.body.copyWith(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
                from: 0.25,
                to: 0.85,
              ),
              if (widget.pending.orderNumber.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s10),
                _staggered(
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.s10, vertical: AppSpace.s4),
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Text(
                      widget.pending.orderNumber,
                      style: text.label.copyWith(color: AppColors.body),
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                  from: 0.2,
                  to: 0.8,
                ),
              ],
              const SizedBox(height: AppSpace.s16),
              Container(height: 1, color: AppColors.dividerSoft),
              const SizedBox(height: AppSpace.s16),
              _staggered(
                Text(
                  AppLocalizations.of(context).ratingQuestion,
                  style: text.sectionTitle.copyWith(color: AppColors.heading),
                  textAlign: TextAlign.center,
                ),
                from: 0.35,
                to: 0.9,
              ),
              const SizedBox(height: AppSpace.s8),
              // النجوم: كل نجمة بتدخل ورا التانية.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    ScaleTransition(
                      scale: CurvedAnimation(
                        parent: _c,
                        curve: Interval(
                          0.35 + (i - 1) * 0.07,
                          (0.55 + (i - 1) * 0.07).clamp(0.6, 1.0),
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: IconButton(
                        onPressed: () => setState(() => _rating = i),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          i <= _rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 38,
                          color: i <= _rating
                              ? AppColors.accentGold
                              : AppColors.disabledText,
                        ),
                      ),
                    ),
                ],
              ),
              // نص واحد بيتغيّر على طول — مفيش تبديل متحرك هنا عشان
              // الكلمة تبان في نفس اللحظة اللي النجمة بتتعلّم فيها.
              Text(
                _rating > 0
                    ? _labelFor(AppLocalizations.of(context), _rating)
                    : AppLocalizations.of(context).ratingStarsHint,
                style: text.caption.copyWith(
                  color: _rating == 0 ? AppColors.muted : AppColors.heading,
                ),
              ),
              if (_rating > 0) ...[
                const SizedBox(height: AppSpace.s10),
                AppTextField(
                  controller: _comment,
                  label: AppLocalizations.of(context).ratingNoteLabel,
                  hint: AppLocalizations.of(context).ratingNoteHint,
                  maxLines: 2,
                ),
              ],
              const SizedBox(height: AppSpace.s16),
              // زرار الإرسال: مقفول بيبان زرار مش بلوك ميت — النص مقروء،
              // وبيصحى (لون التطبيق + ظل) في نفس اللحظة اللي بيختار نجمة.
              _SendButton(
                enabled: _rating > 0 && !_saving,
                busy: _saving,
                onTap: _submit,
              ),
              const SizedBox(height: AppSpace.s4),
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                child: Text(AppLocalizations.of(context).ratingLater,
                    style: text.caption.copyWith(color: AppColors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// زرار «ابعت التقييم» بحالتين واضحتين.
class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.enabled,
    required this.busy,
    required this.onTap,
  });

  final bool enabled;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: 52,
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.accent],
              )
            : null,
        color: enabled ? null : AppColors.inputFill,
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(
          color: enabled ? AppColors.primary : AppColors.inputBorder,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ]
            : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: enabled ? onTap : null,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  )
                : Text(
                    AppLocalizations.of(context).ratingSubmit,
                    style: text.button.copyWith(
                      color: enabled ? AppColors.surface : AppColors.body,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
