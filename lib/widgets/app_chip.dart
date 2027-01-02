import 'package:flutter/material.dart';
import '../core/theme/theme.dart';
import '../core/formatters.dart';

/// Toggle chip used for needs, priorities and filters.
/// Selected = walnut fill; unselected = white with border.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, this.selected = false, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.chipSquare),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.chipSquare),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s11, vertical: AppSpace.s7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.chipSquare),
            border: Border.all(color: selected ? AppColors.primary : AppColors.inputBorder, width: 1.5),
          ),
          child: Text(
            label,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: selected ? AppColors.onAccent : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Status pill: neutral, good, warn, danger.
enum AppPillTone { neutral, good, warn, danger }

class AppPill extends StatelessWidget {
  const AppPill({super.key, required this.label, this.tone = AppPillTone.neutral});

  final String label;
  final AppPillTone tone;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case AppPillTone.good:
        bg = AppColors.successBg;
        fg = AppColors.success;
        border = AppColors.successBorder;
      case AppPillTone.warn:
        bg = AppColors.warmBg;
        fg = AppColors.warm;
        border = AppColors.warmBorder;
      case AppPillTone.danger:
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        border = AppColors.dangerBorder;
      case AppPillTone.neutral:
        bg = AppColors.chip;
        fg = AppColors.ink2;
        border = AppColors.inputBorder;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s7, vertical: AppSpace.s2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: border),
      ),
      child: Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: fg)),
    );
  }
}

/// Counter chip like «٣ من ٨». Uses the warn tone when the limit is reached.
class AppCounterChip extends StatelessWidget {
  const AppCounterChip({super.key, required this.current, required this.max});

  final int current;
  final int max;

  String get _ar => '${arDigits(current)} من ${arDigits(max)}';

  @override
  Widget build(BuildContext context) {
    return AppPill(
      label: _ar,
      tone: current >= max ? AppPillTone.warn : AppPillTone.neutral,
    );
  }
}
