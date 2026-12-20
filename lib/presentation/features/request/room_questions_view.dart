import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// سؤال واحد: عنوان + اختيارات سريعة.
class OmranQuestion {
  const OmranQuestion({
    required this.id,
    required this.title,
    required this.options,
    this.selected,
  });

  final String id;
  final String title;
  final List<String> options;

  /// نص الاختيار المختار، أو null لو لسه.
  final String? selected;
}

/// «الأسئلة» على السلم: كارت لكل سؤال، والاختيارات شيب.
class RoomQuestionsView extends StatelessWidget {
  const RoomQuestionsView({
    super.key,
    required this.intro,
    required this.questions,
    required this.onAnswer,
    required this.onDone,
    this.doneLabel = 'كمّل للمقاسات',
  });

  final String intro;
  final List<OmranQuestion> questions;
  final void Function(OmranQuestion question, String option) onAnswer;
  final VoidCallback onDone;
  final String doneLabel;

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
              const SizedBox(height: AppSpace.s10),
              for (final q in questions) ...[
                _QuestionCard(
                  question: q,
                  onAnswer: (o) => onAnswer(q, o),
                ),
                const SizedBox(height: AppSpace.s10),
              ],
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
              onPressed: onDone,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: Text(doneLabel,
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

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, required this.onAnswer});

  final OmranQuestion question;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.title, style: AppText.of(context).section),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s6,
            runSpacing: AppSpace.s6,
            children: [
              for (final o in question.options)
                _Choice(
                  label: o,
                  selected: question.selected == o,
                  onTap: () => onAnswer(o),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s11, vertical: AppSpace.s6),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: AppText.of(context).caption.copyWith(
                fontSize: AppFont.caption,
                color: selected ? AppColors.primary : AppColors.body,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
        ),
      ),
    );
  }
}
