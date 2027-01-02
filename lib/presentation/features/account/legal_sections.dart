part of 'legal_shared.dart';

/// رأس الصفحة: سطر صغير، العنوان، وشريط «آخر تحديث · الإصدار».
class _Header extends StatelessWidget {
  const _Header({
    required this.kicker,
    required this.title,
    required this.updatedLabel,
    required this.versionLabel,
  });

  final String kicker;
  final String title;
  final String updatedLabel;
  final String versionLabel;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kicker,
          style: AppText.of(context).sectionTitle.copyWith(
                color: AppColors.labelSection),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(
          title,
          style: text.pageTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.s10),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s6,
          children: [
            _MetaChip(
              icon: Icons.update_rounded,
              label: updatedLabel,
            ),
            _MetaChip(
              icon: Icons.bookmark_border_rounded,
              label: versionLabel,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s14),
        Container(height: AppBorder.hairline, color: AppColors.hairline),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s10, vertical: AppSpace.s6),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppIconSize.xs, color: AppColors.faint),
          const SizedBox(width: AppSpace.s6),
          // الليبل بيلفّ جوه الشريحة بدل ما يخرج بره الشاشة: الإنجليزي
          // أطول من العربي («Last updated 12 December 2026»)، والشريحة
          // كانت بتاخد عرضها الطبيعي وتعدّي حد الصفحة.
          Flexible(
            child: Text(
              label,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// «باختصار»: اللي لازم العميل يعرفه من غير ما يقرا الصفحة كلها.
class _Summary extends StatelessWidget {
  const _Summary({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.s14, AppSpace.s12, AppSpace.s14, AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.of(context).sectionTitle.copyWith(
                  color: AppColors.labelSection,
                ),
          ),
          const SizedBox(height: AppSpace.s8),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: EdgeInsets.only(
                  bottom: i == lines.length - AppSpace.s1 ? 0 : AppSpace.s6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s8),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: AppColors.brass,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      lines[i],
                      style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(
                        color: AppColors.body),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// فهرس الأقسام: رقم + عنوان، والضغط بينقلك للقسم.
class _Index extends StatelessWidget {
  const _Index({
    required this.title,
    required this.sections,
    required this.onTap,
  });

  final String title;
  final List<OmranLegalSection> sections;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: AppText.of(context)
                  .sectionTitle
                  .copyWith(color: AppColors.labelSection),
            ),
            const SizedBox(width: AppSpace.s8),
            Text(sectionsCountLabel(AppLocalizations.of(context), sections.length), style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        for (var i = 0; i < sections.length; i++)
          InkWell(
            onTap: () => onTap(i),
            child: Container(
              // ٤٤ على الأقل: صف الفهرس كان ٤١ وده أصغر من حد اللمس المريح.
              constraints: const BoxConstraints(minHeight: 44),
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: i == sections.length - 1
                        ? Colors.transparent
                        : AppColors.hairline,
                  ),
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      _ar(context, i + 1),
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                            color: AppColors.labelSection,
                          ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      sections[i].title,
                      style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(
                        color: AppColors.heading),
                    ),
                  ),
                  // سهم الصف زي أي صف بيفتح حاجة: بيشاور للشمال في RTL.
                  const Icon(Icons.chevron_right,
                      size: AppIconSize.xs, color: AppColors.faint),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// قسم: رقم، عنوان أكبر من النص، خط فاصل، وبعدين النص.
class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    super.key,
    required this.index,
    required this.section,
    required this.isLast,
  });

  final int index;
  final OmranLegalSection section;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Text(
                  _ar(context, index),
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                        color: AppColors.labelSection,
                      ),
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s2),
                  child: Text(section.title, style: text.sectionTitle.copyWith(color: AppColors.heading)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          Container(height: AppBorder.hairline, color: AppColors.hairline),
          const SizedBox(height: AppSpace.s12),
          for (final line in section.lines) _LegalLine(line: line),
          if (section.note != null) ...[
            const SizedBox(height: AppSpace.s6),
            _Note(text: section.note!),
          ],
        ],
      ),
    );
  }
}

/// سطر: «•» = نقطة، غير كده فقرة.
class _LegalLine extends StatelessWidget {
  const _LegalLine({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final trimmed = line.trimLeft();
    final isBullet = trimmed.startsWith('•');
    final body = isBullet ? trimmed.substring(1).trimLeft() : line;
    final style = text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith( color: AppColors.body);
    if (!isBullet) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s10),
        child: Text(body, style: style),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s10),
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.brass,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s10),
          Expanded(child: Text(body, style: style)),
        ],
      ),
    );
  }
}

/// ملاحظة مهمة: خلفية دافية وحد جانبي، مش لون صارخ.
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    // الحد الجانبي البراس مش ممكن يتحدد مع border-radius في نفس الـborder
    // (Flutter بيرمي assertion وقت الرسم لأن ألوان الحدود مش موحدة)، فبقى
    // شريط مرسوم فوق الحد: نفس الشكل بالظبط من غير الـassertion.
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.s12, AppSpace.s10, AppSpace.s12, AppSpace.s12),
          decoration: BoxDecoration(
            color: AppColors.cardTop,
            borderRadius: BorderRadius.circular(AppRadius.row),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Text(
            text,
            style: AppText.of(context)
                .caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.body),
          ),
        ),
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: AppBorder.strong,
            decoration: BoxDecoration(
              color: AppColors.brass,
              borderRadius: BorderRadiusDirectional.horizontal(
                start: Radius.circular(AppRadius.row),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
