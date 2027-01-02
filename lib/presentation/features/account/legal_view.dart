import 'package:flutter/material.dart';

import '../../../core/legal/legal_doc.dart';
import '../../../core/legal/legal_localized.dart';
import '../../../core/theme/theme.dart';
import '../../../core/screen_labels.dart';
import '../../../l10n/app_localizations.dart';

/// ودجت واحد لكل الصفحات القانونية: سياسة الاستبدال، الشروط والأحكام،
/// سياسة الخصوصية. بياخد [LegalDoc] زي ما هو من `lib/core/legal/` — مفيش نص
/// متثبت هنا، فالتلات صفحات بيبقوا نسخة واحدة من نفس الكود.
///
/// الشكل: عمود قراية واحد، مقدمة، فهرس أقسام بينقلك لأي قسم، شريط تقدم
/// فوق، كل قسم بعنوان ١٦/٧٠٠ وخط فاصل، والنقاط بعلامة صغيرة، وآخر سطر
/// تاريخ التحديث.
class OmranLegalView extends StatefulWidget {
  const OmranLegalView({
    super.key,
    required this.doc,
    this.updatedLabel,
  });

  final LegalDoc doc;

  /// آخر تحديث بلغة القارئ. null = حسب لغة الواجهة.
  final String? updatedLabel;

  @override
  State<OmranLegalView> createState() => _OmranLegalViewState();
}

class _OmranLegalViewState extends State<OmranLegalView> {
  final ScrollController _scroll = ScrollController();
  final List<GlobalKey> _keys = [];
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _keys
      ..clear()
      ..addAll(List.generate(widget.doc.sections.length, (_) => GlobalKey()));
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final next = max <= 0 ? 0.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    if ((next - _progress).abs() > 0.01) {
      setState(() => _progress = next);
    }
  }

  Future<void> _jump(int index) async {
    final ctx = _keys[index].currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: AppDuration.base,
      curve: Curves.easeOut,
      alignment: 0.05,
    );
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final text = AppText.of(context);
    return Column(
      children: [
        // شريط تقدم القراية.
        LinearProgressIndicator(
          value: _progress,
          minHeight: 3,
          backgroundColor: AppColors.stepTrack,
          valueColor: const AlwaysStoppedAnimation(AppColors.stepDone),
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s24,
            ),
            children: [
              if (doc.intro.isNotEmpty) ...[
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < doc.intro.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpace.s8),
                        Text(
                          doc.intro[i],
                          style: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.body),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
              ],

              // فهرس الأقسام: بينقلك لأي قسم على طول.
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(AppLocalizations.of(context).contentsLabel,
                            style: text.sectionTitle.copyWith(color: AppColors.heading)),
                        const SizedBox(width: AppSpace.s8),
                        Text(sectionsCountLabel(AppLocalizations.of(context), doc.sections.length),
                            style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s6),
                    for (var i = 0; i < doc.sections.length; i++)
                      InkWell(
                        onTap: () => _jump(i),
                        // ٤٤ على الأقل: صف الفهرس كان ٣٢ وده أصغر من حد
                        // اللمس المريح.
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.s6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${i + 1}',
                                  style: AppText.of(context)
                                      .caption
                                      .copyWith(color: AppColors.labelSection),
                                ),
                              ),
                              const SizedBox(width: AppSpace.s6),
                              Expanded(
                                child: Text(
                                  doc.sections[i].title,
                                  style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(
                                    color: AppColors.body),
                                ),
                              ),
                              const Icon(Icons.chevron_left,
                                  size: AppIconSize.sm,
                                  color: AppColors.faint),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s16),

              for (var i = 0; i < doc.sections.length; i++) ...[
                _SectionBlock(
                  key: _keys[i],
                  index: i + 1,
                  section: doc.sections[i],
                ),
                if (i < doc.sections.length - 1)
                  const SizedBox(height: AppSpace.s16),
              ],

              const SizedBox(height: AppSpace.s24),
              Center(
                child: Text(
                  widget.updatedLabel ??
                      legalLastUpdatedFor(
                          AppLocalizations.of(context).localeName),
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    super.key,
    required this.index,
    required this.section,
  });

  final int index;
  final LegalSection section;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$index.', style: text.caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted).copyWith(
                  color: AppColors.labelSection)),
            const SizedBox(width: AppSpace.s6),
            Expanded(child: Text(section.title, style: text.sectionTitle.copyWith(color: AppColors.heading))),
          ],
        ),
        const SizedBox(height: AppSpace.s6),
        const Divider(height: 1, color: AppColors.hairline),
        const SizedBox(height: AppSpace.s8),
        for (final line in section.lines) _LegalLine(line: line),
      ],
    );
  }
}

/// سطر واحد: النقط بتبقى بعلامة صغيرة، والباقي نص عادي.
class _LegalLine extends StatelessWidget {
  const _LegalLine({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final trimmed = line.trimLeft();
    final isBullet = trimmed.startsWith('•');
    final body = isBullet ? trimmed.substring(1).trimLeft() : line;
    if (!isBullet) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text(body, style: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.body)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s9),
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
            child: Text(body, style: text.body.copyWith(color: AppColors.body).copyWith(color: AppColors.body)),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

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
      child: child,
    );
  }
}
