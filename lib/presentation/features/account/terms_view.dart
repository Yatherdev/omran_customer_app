import 'package:flutter/material.dart';

import 'legal_shared.dart';

/// «الشروط والأحكام» — نفس هيكل صفحة القراية، بعنوانها ونصّها.
class TermsView extends StatelessWidget {
  const TermsView({
    super.key,
    this.doc = kTermsDoc,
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
