import 'package:flutter/material.dart';

import '../../../core/legal/legal_localized.dart';
import '../../../l10n/app_localizations.dart';
import 'legal_shared.dart';

/// «الشروط والأحكام» — نفس هيكل صفحة القراية، بعنوانها ونصّها.
class TermsView extends StatelessWidget {
  const TermsView({
    super.key,
    this.doc,
    this.onDownload,
    this.onPrint,
  });

  /// لو محددة، بتتغلب على لغة الواجهة. الشاشة نفسها بتاخد نسخة اللغة.
  final OmranLegalDoc? doc;
  final VoidCallback? onDownload;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    final page = doc ?? termsDocFor(AppLocalizations.of(context).localeName);
    return OmranLegalPage(
      kicker: page.kicker,
      title: page.title,
      updatedLabel: page.updatedLabel,
      versionLabel: page.versionLabel,
      sections: page.sections,
      intro: page.intro,
      summary: page.summary,
      onDownload: onDownload,
      onPrint: onPrint,
    );
  }
}
