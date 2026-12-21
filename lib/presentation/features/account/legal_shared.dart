import 'package:flutter/material.dart';

import '../../../core/legal/legal_content.dart';
import '../../../core/theme/theme.dart';

export '../../../core/legal/legal_content.dart';

/// أرقام عربية-هندية، زي باقي التطبيق («أوضة ١ · صورة ٢»).
String _ar(int n) => '$n'.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => const ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'][
          int.parse(m.group(0)!)],
    );

/// الهيكل المشترك لصفحات «سياسة الخصوصية» و«الشروط والأحكام».
///
/// الفكرة: صفحة قراية مش كارت. مفيش كارت حوالين النص، الأقسام مفصولة
/// بمسافة وخط رفيع، عرض السطر مضبوط على مقاس الشاشة، وعناوين الأقسام
/// أكبر من النص بدرجة واضحة. الفهرس بينقلك لأي قسم، والتقدم فوق بيقول
/// إنت فين في الصفحة.
class OmranLegalPage extends StatefulWidget {
  const OmranLegalPage({
    super.key,
    required this.kicker,
    required this.title,
    required this.updatedLabel,
    required this.versionLabel,
    required this.sections,
    this.intro = const <String>[],
    this.summary = const <String>[],
    this.summaryTitle = 'باختصار',
    this.indexTitle = 'المحتويات',
    this.footerOwner = 'عمران للأثاث والتصنيع',
    this.onDownload,
    this.onPrint,
  });

  /// سطر صغير فوق العنوان: «سياسة الخصوصية».
  final String kicker;
  final String title;

  /// «آخر تحديث ١٢ ديسمبر ٢٠٢٦».
  final String updatedLabel;

  /// «الإصدار ٣».
  final String versionLabel;
  final List<OmranLegalSection> sections;
  final List<String> intro;
  final List<String> summary;
  final String summaryTitle;
  final String indexTitle;
  final String footerOwner;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  State<OmranLegalPage> createState() => _OmranLegalPageState();
}

class _OmranLegalPageState extends State<OmranLegalPage> {
  final ScrollController _scroll = ScrollController();
  final List<GlobalKey> _keys = [];
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _keys
      ..clear()
      ..addAll(List.generate(widget.sections.length, (_) => GlobalKey()));
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final next = max <= 0 ? 0.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    if ((next - _progress).abs() > 0.01) setState(() => _progress = next);
  }

  Future<void> _jump(int index) async {
    final ctx = _keys[index].currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: AppDuration.base,
      curve: Curves.easeOut,
      alignment: 0.04,
    );
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      children: [
        _ReadProgress(value: _progress),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s16,
              AppSpace.screenPadding,
              AppSpace.s28,
            ),
            children: [
              _Header(
                kicker: widget.kicker,
                title: widget.title,
                updatedLabel: widget.updatedLabel,
                versionLabel: widget.versionLabel,
              ),
              if (widget.intro.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s12),
                for (var i = 0; i < widget.intro.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpace.s10),
                  Text(
                    widget.intro[i],
                    style: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith(color: AppColors.body).copyWith(
                      color: AppColors.body),
                  ),
                ],
              ],
              if (widget.summary.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s16),
                _Summary(title: widget.summaryTitle, lines: widget.summary),
              ],
              if (widget.sections.length > 1) ...[
                const SizedBox(height: AppSpace.s16),
                _Index(
                  title: widget.indexTitle,
                  sections: widget.sections,
                  onTap: _jump,
                ),
              ],
              const SizedBox(height: AppSpace.s20),
              for (var i = 0; i < widget.sections.length; i++) ...[
                _SectionBlock(
                  key: _keys[i],
                  index: i + 1,
                  section: widget.sections[i],
                  isLast: i == widget.sections.length - 1,
                ),
              ],
              const SizedBox(height: AppSpace.s20),
              _Footer(
                updatedLabel: widget.updatedLabel,
                versionLabel: widget.versionLabel,
                owner: widget.footerOwner,
              ),
            ],
          ),
        ),
        if (widget.onDownload != null || widget.onPrint != null)
          _Actions(onDownload: widget.onDownload, onPrint: widget.onPrint),
      ],
    );
  }
}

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
          Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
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
                  bottom: i == lines.length - 1 ? 0 : AppSpace.s6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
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
            Text('${sections.length} أقسام', style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        for (var i = 0; i < sections.length; i++)
          InkWell(
            onTap: () => onTap(i),
            child: Container(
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
                      _ar(i + 1),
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
                  _ar(index),
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                        color: AppColors.labelSection,
                      ),
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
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
            padding: const EdgeInsets.only(top: 10),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.s12, AppSpace.s10, AppSpace.s12, AppSpace.s12),
      decoration: BoxDecoration(
        color: AppColors.cardTop,
        borderRadius: BorderRadius.circular(AppRadius.row),
        border: const BorderDirectional(
          top: BorderSide(color: AppColors.hairline),
          bottom: BorderSide(color: AppColors.hairline),
          end: BorderSide(color: AppColors.hairline),
          start: BorderSide(color: AppColors.brass, width: AppBorder.strong),
        ),
      ),
      child: Text(
        text,
        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: AppColors.body),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.updatedLabel,
    required this.versionLabel,
    required this.owner,
  });

  final String updatedLabel;
  final String versionLabel;
  final String owner;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      children: [
        Container(height: AppBorder.hairline, color: AppColors.hairline),
        const SizedBox(height: AppSpace.s12),
        Text('$versionLabel · $updatedLabel',
            style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted), textAlign: TextAlign.center),
        const SizedBox(height: AppSpace.s4),
        Text(owner, style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(color: AppColors.muted), textAlign: TextAlign.center),
      ],
    );
  }
}

/// شريط سفلي: تنزيل PDF وطباعة.
class _Actions extends StatelessWidget {
  const _Actions({required this.onDownload, required this.onPrint});

  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Row(
        children: [
          if (onPrint != null)
            Expanded(
              child: SizedBox(
                height: AppSize.button,
                child: OutlinedButton.icon(
                  onPressed: onPrint,
                  icon: const Icon(Icons.print_outlined,
                      size: AppIconSize.md, color: AppColors.primary),
                  label: Text(
                    'اطبع',
                    style: AppText.of(context)
                        .button
                        .copyWith(color: AppColors.primary),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.inputBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
            ),
          if (onPrint != null && onDownload != null)
            const SizedBox(width: AppSpace.s8),
          if (onDownload != null)
            Expanded(
              child: SizedBox(
                height: AppSize.button,
                child: FilledButton.icon(
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_rounded,
                      size: AppIconSize.md, color: AppColors.onAccent),
                  label: Text(
                    'نزّل PDF',
                    style: AppText.of(context)
                        .button
                        .copyWith(color: AppColors.onAccent),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// شريط تقدّم القراية: بيتملى من بداية السطر (يمين في RTL) للآخر.
/// LinearProgressIndicator بيرسم من الشمال على طول، فبنبنيه بنفسنا.
class _ReadProgress extends StatelessWidget {
  const _ReadProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      color: AppColors.stepTrack,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          heightFactor: 1,
          child: const ColoredBox(color: AppColors.stepDone),
        ),
      ),
    );
  }
}
