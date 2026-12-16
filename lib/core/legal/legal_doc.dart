/// نموذج الوثائق القانونية: عنوان القسم + سطور نصه.
/// كل وثيقة في ملف مستقل جوه نفس المجلد، والنص فيها ثابت (const) عشان يتحدث بسهولة.
class LegalSection {
  const LegalSection({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

class LegalDoc {
  const LegalDoc({required this.intro, required this.sections});

  /// مقدمة الوثيقة قبل أول قسم (فاضية لو مفيش).
  final List<String> intro;
  final List<LegalSection> sections;
}

/// تاريخ آخر تحديث للوثائق التلاتة، بيتعرض في آخر كل وثيقة.
const String kLegalLastUpdated = 'آخر تحديث: ١٦ ديسمبر ٢٠٢٦';
