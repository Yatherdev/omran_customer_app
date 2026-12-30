import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/legal/legal_content.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/screen_labels.dart';
import '../../../core/workshop_info.dart';
import '../../../core/ui_copy.dart';

export '../../../core/legal/legal_content.dart';

part 'legal_sections.dart';
part 'legal_chrome.dart';

/// أرقام بلغة الواجهة، زي باقي التطبيق («أوضة ١ · صورة ٢»).
String _ar(BuildContext context, int n) =>
    AppFormats.of(AppLocalizations.of(context).localeName).digits(n);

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
    this.summaryTitle,
    this.indexTitle,
    this.footerOwner,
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
  final String? summaryTitle;
  final String? indexTitle;
  /// اسم الشركة تحت الصفحة. null = حسب لغة الواجهة.
  final String? footerOwner;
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
                    style: text.body
                        .copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.body)
                        .copyWith(color: AppColors.body),
                  ),
                ],
              ],
              if (widget.summary.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s16),
                _Summary(
                  title:
                      widget.summaryTitle ??
                      AppLocalizations.of(context).inShort,
                  lines: widget.summary,
                ),
              ],
              if (widget.sections.length > 1) ...[
                const SizedBox(height: AppSpace.s16),
                _Index(
                  title:
                      widget.indexTitle ??
                      AppLocalizations.of(context).contentsLabel,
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
                owner: widget.footerOwner ??
                    (AppLocalizations.of(context).localeName == 'en'
                        ? WorkshopInfo.nameEn
                        : WorkshopInfo.name),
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
