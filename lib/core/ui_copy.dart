import '../l10n/app_localizations.dart';

/// نص مكتوب جوه الكود بلغتين: العربي زي ما هو، والإنجليزي مكتوب كإنجليزي.
///
/// المواضع اللي كانت عربي ثابت وبتظهر للعميل الإنجليزي اتنقلت هنا بدل ما
/// تتكرر في كل ملف. أي نص جديد بيتكتب مرة واحدة في المكان اللي بيستخدمه.
String uiCopy(
  AppLocalizations l10n, {
  required String ar,
  required String en,
}) => l10n.localeName == 'en' ? en : ar;
