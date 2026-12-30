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

/// قسم «التواصل» في آخر كل وثيقة قانونية. نفس الأرقام والعنوان في التلاتة،
/// فمكتوب مرة واحدة.
const legalContactSection = LegalSection(
  title: 'التواصل',
  lines: <String>[
    '• رقم الهاتف: ٠١٥٠٧١١٦٣١٥ و ٠١٠٦٥٧٥٧٧٧٣.',
    '• العنوان: طريق جمصة الساحلي، الروضة، طلخا، الدقهلية.',
    '• أوقات العمل: من ٩ صباحًا حتى ٨ مساءً، من السبت إلى الخميس، والجمعة أجازة.',
    '• التواصل من خلال التطبيق متاح في أي وقت.',
  ],
);

/// تاريخ آخر تحديث الوثائق بالإنجليزي. الأرقام لاتينية زي باقي الإنجليزي.
const String kLegalLastUpdatedEn = 'Last updated: 16 December 2026';

/// قسم «التواصل» بالإنجليزي — نفس الأرقام والعنوان.
const legalContactSectionEn = LegalSection(
  title: 'Contact',
  lines: <String>[
    '• Phone: 01507116315 and 01065757773.',
    '• Address: Gamasa coastal road, El Rawda, Talkha, Dakahlia.',
    '• Working hours: 9 am to 8 pm, Saturday to Thursday. Friday is a day off.',
    '• Contact through the app is available at any time.',
  ],
);
