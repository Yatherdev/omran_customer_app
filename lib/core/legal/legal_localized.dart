import 'legal_content.dart';
import 'legal_doc.dart';
import 'legal_replacement_warranty.dart';

/// اختيار نسخة الوثيقة القانونية حسب لغة التطبيق.
///
/// العربي هو النص المعتمد ومش بيتغيّر، والإنجليزي نسخة كاملة جنبه في نفس
/// الملف. أي شاشة قانونية بتاخد الوثيقة من هنا، فمفيش نص عربي بيتعرض
/// لعميل إنجليزي.
bool _isEnglish(String languageCode) => languageCode == 'en';

/// سياسة الخصوصية بلغة القارئ.
OmranLegalDoc privacyDocFor(String languageCode) =>
    _isEnglish(languageCode) ? kPrivacyDocEn : kPrivacyDoc;

/// الشروط والأحكام بلغة القارئ.
OmranLegalDoc termsDocFor(String languageCode) =>
    _isEnglish(languageCode) ? kTermsDocEn : kTermsDoc;

/// سياسة الاستبدال والضمان بلغة القارئ.
LegalDoc replacementWarrantyDocFor(String languageCode) => _isEnglish(languageCode)
    ? legalReplacementWarrantyDocEn
    : legalReplacementWarrantyDoc;

/// سطر «آخر تحديث» أسفل صفحة القراءة.
String legalLastUpdatedFor(String languageCode) =>
    _isEnglish(languageCode) ? kLegalLastUpdatedEn : kLegalLastUpdated;
