import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/formatters.dart';

/// قسم واحد في قايمة الأقسام.
class OmranSectionChoice {
  const OmranSectionChoice({
    required this.id,
    required this.title,
    required this.caption,
    this.icon,
    this.iconPaths,
  });

  final String id;
  final String title;
  final String caption;
  final IconData? icon;
  final String? iconPaths;
}

/// «أقسام الطلب» على السلم: سطر تعريفي + كارت أقسام بيتختار منه أكتر من
/// أوضة + عدّاد الاختيار + زرار واحد.
class SectionsPickerView extends StatelessWidget {
  const SectionsPickerView({
    super.key,
    required this.intro,
    required this.sections,
    required this.selectedIds,
    required this.onToggle,
    required this.onDone,
    this.actionLabel,
  });

  final String intro;
  final List<OmranSectionChoice> sections;

  /// الأوض اللي اتاختارت لحد دلوقتي.
  final Set<String> selectedIds;

  /// ضغطة على قسم: بتضيفه أو بتشيله.
  final ValueChanged<OmranSectionChoice> onToggle;
  final VoidCallback onDone;
  final String? actionLabel;



  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              Text(intro,
                  style: AppText.of(context)
                      .caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpace.s12),
              OmranGroupCard(children: [
                for (final s in sections)
                  // اختيار واحد بس: الصف المختار بيتلوّن، والباقي سهم عادي
                  // بيختار وينقل.
                  Container(
                    decoration: BoxDecoration(
                      color: selectedIds.contains(s.id)
                          ? AppColors.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.row),
                    ),
                    child: OmranListRow(
                      label: s.title,
                      meta: s.caption,
                      icon: s.icon,
                      iconPaths: s.iconPaths,
                      onTap: () => onToggle(s),
                    ),
                  ),
              ]),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s10,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
            height: AppSize.button,
            width: double.infinity,
            child: FilledButton(
              onPressed: selectedIds.isEmpty ? null : onDone,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: Text(actionLabel ?? AppLocalizations.of(context).continueToQuestions,
                  style: AppText.of(context)
                      .button
                      .copyWith(color: AppColors.onAccent)),
            ),
          ),
            ],
          ),
        ),
      ],
    );
  }
}
