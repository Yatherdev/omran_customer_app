import 'package:flutter/material.dart';

import 'legal_shared.dart';

/// «سياسة الخصوصية» — صفحة قراية، مش كارت نص.
///
/// النص من `kPrivacyDoc` في `lib/core/legal/legal_content.dart`، والشكل
/// هنا بس: عنوان، آخر تحديث، «باختصار»، فهرس، وأقسام مرقّمة.
class PrivacyView extends StatelessWidget {
  const PrivacyView({
    super.key,
    this.doc = kPrivacyDoc,
    this.onDownload,
    this.onPrint,
  });

  final OmranLegalDoc doc;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return OmranLegalPage(
      kicker: doc.kicker,
      title: doc.title,
      updatedLabel: doc.updatedLabel,
      versionLabel: doc.versionLabel,
      sections: doc.sections,
      intro: doc.intro,
      summary: doc.summary,
      onDownload: onDownload,
      onPrint: onPrint,
    );
  }
}
