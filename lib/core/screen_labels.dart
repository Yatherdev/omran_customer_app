/// نصوص قصيرة على شاشات ثابتة، مكتوبة مرة واحدة بلغتين.
///
/// العربي هنا هو نفسه اللي كان مكتوب في الودجت بالحرف، والإنجليزي جنبه.
library;

import '../l10n/app_localizations.dart';

/// عدد الأقسام في فهرس صفحة قانونية.
String sectionsCountLabel(AppLocalizations l10n, int count) =>
    l10n.localeName == 'en'
        ? (count == 1 ? '1 section' : '$count sections')
        : '$count أقسام';

/// السطر تحت اسم عمران في شاشة «عن التطبيق».
String aboutTagline(AppLocalizations l10n) => l10n.localeName == 'en'
    ? 'Furniture and manufacturing from Omran'
    : 'من عمران للأثاث والتصنيع';

/// عنوان شاشة عرض السعر لما ميكونش متاح.
String quoteUnavailableTitle(AppLocalizations l10n) =>
    l10n.localeName == 'en' ? 'The offer is not available right now' : 'العرض مش متاح دلوقتي';
