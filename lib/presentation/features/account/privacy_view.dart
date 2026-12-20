import 'package:flutter/material.dart';

import 'legal_shared.dart';

/// «سياسة الخصوصية» — صفحة قراية، مش كارت نص.
///
/// النص نفسه جاي من `sections` (من `lib/core/legal/`)، والشكل هنا بس:
/// عنوان، آخر تحديث، «باختصار»، فهرس، وأقسام مرقّمة.
class PrivacyView extends StatelessWidget {
  const PrivacyView({
    super.key,
    required this.sections,
    required this.updatedLabel,
    required this.versionLabel,
    this.intro = const <String>[],
    this.summary = const <String>[],
    this.onDownload,
    this.onPrint,
  });

  final List<OmranLegalSection> sections;
  final String updatedLabel;
  final String versionLabel;
  final List<String> intro;
  final List<String> summary;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return OmranLegalPage(
      kicker: 'قانوني',
      title: 'سياسة الخصوصية',
      updatedLabel: updatedLabel,
      versionLabel: versionLabel,
      sections: sections,
      intro: intro,
      summary: summary,
      onDownload: onDownload,
      onPrint: onPrint,
    );
  }
}
