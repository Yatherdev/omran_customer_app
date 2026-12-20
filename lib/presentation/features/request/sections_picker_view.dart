import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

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

/// «أقسام الطلب المفرد» على السلم: سطر تعريفي + كارت أقسام + زرار واحد.
class SectionsPickerView extends StatelessWidget {
  const SectionsPickerView({
    super.key,
    required this.intro,
    required this.sections,
    required this.onPick,
    this.actionLabel = 'اختار قسم',
  });

  final String intro;
  final List<OmranSectionChoice> sections;
  final ValueChanged<OmranSectionChoice> onPick;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            children: [
              Text(intro,
                  style: AppText.of(context)
                      .caption
                      .copyWith(color: AppColors.muted, height: 1.7)),
              const SizedBox(height: AppSpace.s12),
              OmranGroupCard(children: [
                for (final s in sections)
                  OmranListRow(
                    label: s.title,
                    meta: s.caption,
                    icon: s.icon,
                    iconPaths: s.iconPaths,
                    onTap: () => onPick(s),
                  ),
              ]),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenPadding,
            AppSpace.s10,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            height: AppSize.button,
            width: double.infinity,
            child: FilledButton(
              onPressed: sections.isEmpty ? null : () => onPick(sections.first),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: Text(actionLabel,
                  style: AppType.of(context)
                      .button
                      .copyWith(color: AppColors.onAccent)),
            ),
          ),
        ),
      ],
    );
  }
}
