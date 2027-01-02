import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/theme.dart';
import '../core/ui_copy.dart';
import '../l10n/app_localizations.dart';

/// شريط نسبة المدفوع: مسار بيج، الجزء المدفوع منه بلون العلامة، والنسبة في وسطه.
///
/// واحد للدفعات وللحساب المالي — الشكل لازم يفضل نفسه في المكانين.
class PaidProgressBar extends StatelessWidget {
  const PaidProgressBar({
    super.key,
    required this.paidPct,
    this.showLabel = true,
  });

  /// النسبة بالكامل (٠ إلى ١٠٠).
  final int paidPct;

  /// النسبة جوه الشريط. لو false، الشريط بيرجع رفيع والنسبة بتتكتب في سطر
  /// فوقه — الشكل الهادي اللي صفحة الدفعات بتستخدمه.
  final bool showLabel;

  static const double _minFill = 18;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final track = constraints.maxWidth;
        // الحد الأدنى للشريط الرفيع بس: الشريط اللي جواه النسبة بيفضل زي ما هو.
        final minFill = showLabel ? 0.0 : _minFill;
        final fill = (track * (paidPct / 100).clamp(0.0, 1.0)).clamp(
          track < minFill ? track : minFill,
          track,
        );
        final bar = SizedBox(
          height: showLabel ? 20 : 6,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: showLabel ? AppColors.inputFill : AppColors.barTrack,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: fill,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                  ),
                ),
              ),
              if (showLabel)
                Center(
                  // النسبة على خلفية بيضا صغيرة عشان تتقرا فوق الجزء المدفوع وفوق الفاضي.
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${AppFormats.of(AppLocalizations.of(context).localeName).digits(paidPct)}'
                      '${AppFormats.of(AppLocalizations.of(context).localeName).isArabic ? '٪' : '%'} '
                      '${uiCopy(AppLocalizations.of(context), ar: 'مدفوع', en: 'paid')}',
                      style: AppText.of(
                        context,
                      ).caption.copyWith(color: AppColors.heading),
                    ),
                  ),
                ),
            ],
          ),
        );
        return bar;
      },
    );
  }
}
