import 'package:flutter/material.dart';

import '../../../core/legal/legal_localized.dart';
import '../../../l10n/app_localizations.dart';
import 'legal_shared.dart';

/// «سياسة الخصوصية» — صفحة قراية، مش كارت نص.
///
/// النص من `kPrivacyDoc` في `lib/core/legal/legal_content.dart`، والشكل
/// هنا بس: عنوان، آخر تحديث، «باختصار»، فهرس، وأقسام مرقّمة.
class PrivacyView extends StatelessWidget {
  const PrivacyView({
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
    final page =
        doc ?? privacyDocFor(AppLocalizations.of(context).localeName);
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
