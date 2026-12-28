part of 'stage_detail_screen.dart';

/// «ملاحظات ورشة …» + فقاعة الملاحظة.
class _StageNoteSection extends StatelessWidget {
  const _StageNoteSection({required this.stageTitle, required this.note});

  final String stageTitle;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s24),
        Text(
          AppLocalizations.of(context).prodStageNotes(stageTitle),
          style: AppText.of(
            context,
          ).sectionTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.s10),
        _NoteBubble(note: note),
      ],
    );
  }
}

/// كارت سبب التأخير.
class _DelayCard extends StatelessWidget {
  const _DelayCard({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return _card(
      context,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TintedIcon(
            icon: Icons.schedule_outlined,
            color: AppColors.error,
            tint: AppColors.redTint,
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(
              AppLocalizations.of(context).prodDelayReason(reason),
              style: AppText.of(context).body.copyWith(
                color: AppColors.error,
                height: _kDelayLineHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// فقاعة ملاحظة الورشة، وصورة المهندس على اليمين.
class _NoteBubble extends StatelessWidget {
  const _NoteBubble({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(_kNoteRadius),
                topEnd: Radius.circular(_kNoteRadius),
                bottomEnd: Radius.circular(_kNoteRadius),
                bottomStart: Radius.circular(_kNoteTailRadius),
              ),
            ),
            child: Text(
              note,
              style: text.body.copyWith(
                color: AppColors.heading,
                height: _kNoteLineHeight,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s8),
        Container(
          width: _kAvatarSize,
          height: _kAvatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: AppColors.hairline),
          ),
          child: const Icon(
            Icons.person_outline,
            size: _kAvatarIconSize,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

/// كارت عمودين: تاريخ البدء والتسليم المتوقع.
class _DatesCard extends StatelessWidget {
  const _DatesCard({required this.happened, required this.expected});

  final String happened;
  final String expected;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    Widget col(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.caption.copyWith(color: AppColors.faint),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: text.cardTitle.copyWith(color: AppColors.heading),
            ),
          ),
        ],
      ),
    );
    return SurfaceCard(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            col(AppLocalizations.of(context).prodStartDate, happened.isEmpty ? AppLocalizations.of(context).prodNotStartedYet : happened),
            const VerticalDivider(
              width: AppSpace.s16,
              thickness: 1,
              color: AppColors.hairline,
            ),
            col(
              AppLocalizations.of(context).prodExpectedDeliveryLabel,
              expected.isEmpty ? AppLocalizations.of(context).prodNotSetYet : expected,
            ),
          ],
        ),
      ),
    );
  }
}


