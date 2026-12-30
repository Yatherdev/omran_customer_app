// محتوى الصفحات القانونية — نص واحد لكل صفحة، والفيو بيلفّ عليه.
//
// القاعدة: مفيش أي مدة رقمية في النص (أيام، شهور، سنين). أي مدة بتتحدد
// في العقد. الأرقام التانية (نسب الدفع مثلًا) مسموحة.
//
// الشكل: كل قسم عنوان + سطور. السطر اللي بيبدأ بـ «•» بيطلع نقطة،
// وغيره فقرة. الملاحظة المهمة بتيجي في note وبتظهر في صندوق مميّز.

/// قسم في صفحة قانونية.
class OmranLegalSection {
  const OmranLegalSection({
    required this.title,
    required this.lines,
    this.note,
  });

  final String title;
  final List<String> lines;
  final String? note;
}

/// مستند قانوني كامل: عنوان الصفحة، تاريخ التحديث، الملخص، والأقسام.
class OmranLegalDoc {
  const OmranLegalDoc({
    required this.kicker,
    required this.title,
    required this.updatedLabel,
    required this.versionLabel,
    required this.sections,
    this.intro = const <String>[],
    this.summary = const <String>[],
  });

  final String kicker;
  final String title;
  final String updatedLabel;
  final String versionLabel;
  final List<OmranLegalSection> sections;
  final List<String> intro;
  final List<String> summary;
}

/// سياسة الخصوصية.
const OmranLegalDoc kPrivacyDoc = OmranLegalDoc(
  kicker: 'قانوني',
  title: 'سياسة الخصوصية',
  updatedLabel: 'آخر تحديث ١٢ ديسمبر ٢٠٢٦',
  versionLabel: 'الإصدار ٣',
  intro: <String>[
    'الصفحة دي بتوضّح إزاي بنحمي بياناتك وإيه اللي بنعمله بيها.',
  ],
  summary: <String>[
    'مش بنبيع بياناتك ولا بنشاركها للدعاية.',
    'الصور والمقاسات بتستخدم لتجهيز طلبك بس.',
    'تقدر تطلب مسح بياناتك في أي وقت.',
  ],
  sections: <OmranLegalSection>[
    OmranLegalSection(
      title: 'البيانات اللي بنجمعها',
      lines: <String>[
        'لما تعمل حساب أو تطلب تصميم، بناخد منك بيانات محدودة وبس: الاسم، رقم الموبايل، العنوان اللي هيتم التنفيذ فيه، وصور الأوضة أو المكان اللي بعتّها.',
        '• بيانات الحساب: الاسم ورقم الموبايل والبريد الإلكتروني لو كتبته.',
        '• بيانات الطلب: الأوض، المقاسات، الصور، والملاحظات اللي بتكتبها للخبير.',
        '• بيانات الدفع: إحنا مش بنحتفظ ببيانات كارت. التحويل بيتم على تطبيق البنك أو المحفظة، وإحنا بنشوف إثبات التحويل بس.',
        '• بيانات الاستخدام: الصفحات اللي بتفتحها جوه التطبيق، عشان نعرف نصلّح اللي بيتعب فيه.',
      ],
    ),
    OmranLegalSection(
      title: 'ليه بنستخدم البيانات',
      lines: <String>[
        'الاستخدام مرتبط بالطلب نفسه. مفيش بيع بيانات ولا استخدام لدعاية من طرف تالت.',
        '• تجهيز عرض السعر والتصميم ومراجعته معاك.',
        '• التوصيل والتنفيذ ومتابعة المراحل مع فريق التركيب.',
        '• خدمة الضمان بعد التسليم، لو احتجت تصليح أو تعديل.',
        '• إشعارات الطلب: تأكيد العرض، ميعاد الزيارة، وجاهزية التسليم.',
      ],
    ),
    OmranLegalSection(
      title: 'مين بيشوف بياناتك',
      lines: <String>[
        'فريق عمران بس، وبالقدر اللي محتاجه كل واحد لشغلته.',
        '• مهندس المعاينة بيشوف العنوان والمقاسات والصور.',
        '• الورشة بتشوف أمر الشغل والمقاسات، من غير رقم موبايلك.',
        '• خدمة الرسايل بتاعة الإشعارات بتوصّل الرسالة، ومش بتستخدم الرقم لأي غرض تاني.',
      ],
      note: 'مفيش مشاركة لبياناتك مع أي جهة للدعاية أو التسويق.',
    ),
    OmranLegalSection(
      title: 'مدة الاحتفاظ',
      lines: <String>[
        'بنحتفظ ببيانات الطلب مدة الضمان، وبعدها بنمسحها. بنحتفظ بيها لأننا محتاجين نرجع للمقاسات لو حصل تعديل.',
        'الصور بتتحفظ كمرجع للتصميم، وتقدر تطلب مسحها في أي وقت بعد التسليم.',
      ],
    ),
    OmranLegalSection(
      title: 'حقوقك',
      lines: <String>[
        '• تعرف إيه البيانات اللي عندنا عنك.',
        '• تطلب تصحيح أي بيانات غلط، زي العنوان أو الرقم.',
        '• تطلب مسح الصور أو الحساب، وبننفذ طلب المسح في أقرب وقت بعد التأكيد.',
        '• توقف الإشعارات التسويقية من إعدادات التطبيق.',
      ],
    ),
    OmranLegalSection(
      title: 'الكوكيز والتطبيق',
      lines: <String>[
        'التطبيق مش بيعتمد على كوكيز زي المتصفح. بنستخدم تخزين محلي بسيط عشان تفضل مسجل دخول وتفتح طلبك من غير ما تكتب البيانات كل مرة.',
      ],
    ),
    OmranLegalSection(
      title: 'أمان البيانات',
      lines: <String>[
        'البيانات بتتخزن مشفّرة، والوصول محدود بالأدوار: اللي بيشوف بياناتك هو اللي شغال على طلبك.',
        'لو حصل أي وصول غير مصرح، بنبلغك وبنقولك إيه اللي حصل وإيه اللي عملناه.',
      ],
    ),
    OmranLegalSection(
      title: 'التعديلات والتواصل',
      lines: <String>[
        'لو غيّرنا حاجة في السياسة، بنحدّث التاريخ فوق وبنبلّغك جوه التطبيق قبل ما التغيير يسري.',
        'لأي سؤال عن بياناتك: كلّمنا على واتساب أو من صفحة «حسابي» ← «تواصل معنا».',
      ],
    ),
  ],
);

/// الشروط والأحكام.
const OmranLegalDoc kTermsDoc = OmranLegalDoc(
  kicker: 'قانوني',
  title: 'الشروط والأحكام',
  updatedLabel: 'آخر تحديث ١٢ ديسمبر ٢٠٢٦',
  versionLabel: 'الإصدار ٣',
  intro: <String>[
    'الصفحة دي بتوضّح شروط التعامل بينك وبين عمران من أول الطلب لحد الضمان.',
  ],
  summary: <String>[
    'الدفع ٤٠٪ تعاقد، ٣٠٪ قبل التنفيذ، ٣٠٪ عند التسليم.',
    'مدة التنفيذ بتتحدد في العقد حسب الطلب.',
    'مدة الضمان بتتحدد في العقد حسب الخامات والشغل.',
  ],
  sections: <OmranLegalSection>[
    OmranLegalSection(
      title: 'التعريفات',
      lines: <String>[
        '«عمران» هي الشركة اللي بتقدم خدمة تصميم وتنفيذ الأثاث. «العميل» هو اللي بيعمل الطلب من التطبيق. «الطلب» هو الأوض والأعمال المتفق عليها في العرض المعتمد.',
      ],
    ),
    OmranLegalSection(
      title: 'نطاق الخدمة',
      lines: <String>[
        'بنقدم تصميم الأوض ورفع المقاسات والتنفيذ والتركيب. الخدمة بتبدأ بطلب في التطبيق وبتنتهي بالتسليم والضمان.',
        '• التصميم بيتم بعد المعاينة أو بعد رفع صور ومقاسات واضحة.',
        '• المقاسات النهائية بتتأكد في المعاينة، والعرض بيتعدل لو المقاس اختلف.',
      ],
    ),
    OmranLegalSection(
      title: 'العرض والسعر',
      lines: <String>[
        'السعر في العرض ساري للمدة المكتوبة فيه، وبعدها بيتم مراجعته. السعر بيشمل التصنيع والتركيب داخل النطاق المذكور.',
        '• أي إضافة بعد اعتماد العرض بتتسعّر في عرض مستقل.',
        '• السعر مش بيشمل نقل لو المكان خارج النطاق المكتوب.',
      ],
    ),
    OmranLegalSection(
      title: 'الدفع',
      lines: <String>[
        'الدفع على ٣ دفعات: ٤٠٪ عند التعاقد، ٣٠٪ قبل التنفيذ، ٣٠٪ عند التسليم.',
        '• الدفعة بتتحسب واصلة لما يتأكد التحويل.',
        '• بنبعت إيصال لكل دفعة على واتساب.',
      ],
      note: 'مفيش تنفيذ بيبدأ قبل تأكيد الدفعة الأولى.',
    ),
    OmranLegalSection(
      title: 'التنفيذ والمدة',
      lines: <String>[
        'مدة التنفيذ بتتحدد في العقد حسب الطلب.',
        '• أي تأخير في اختيار الخامات أو الألوان بيأجل الميعاد بنفس المدة.',
        '• بنبلغك بأي تغيير في الميعاد قبل حصوله.',
      ],
    ),
    OmranLegalSection(
      title: 'التعديل والإلغاء',
      lines: <String>[
        '• التعديل مجاني قبل بدء التصنيع.',
        '• بعد بدء التصنيع، التعديل بيتسعّر حسب الشغل اللي اتعمل.',
        '• الإلغاء قبل التصنيع بيرجّع المدفوع كامل.',
        '• الإلغاء بعد التصنيع بيرجّع المدفوع بعد خصم تكلفة الشغل المنفذ.',
      ],
    ),
    OmranLegalSection(
      title: 'الضمان',
      lines: <String>[
        'مدة الضمان بتتحدد في العقد حسب الخامات والشغل، ومش بيشمل سوء الاستخدام أو الرطوبة أو التعديل من غيرنا.',
        '• بنحدد ميعاد الزيارة معاك بعد البلاغ.',
        '• قطع الغيار بتتوفر مدة الضمان.',
      ],
    ),
    OmranLegalSection(
      title: 'المسؤولية والتسوية',
      lines: <String>[
        'مسؤوليتنا محدودة بقيمة الطلب. أي خلاف بيتحل وديًا الأول، ولو مااتحلش بيتم اللجوء للجهة المختصة في مصر.',
        'الشروط دي بتخضع لقوانين جمهورية مصر العربية.',
      ],
    ),
  ],
);

/// سياسة الخصوصية — النسخة الإنجليزية. نفس الأقسام بنفس الترتيب، مكتوبة
/// إنجليزي من الأول مش مترجمة كلمة بكلمة.
const OmranLegalDoc kPrivacyDocEn = OmranLegalDoc(
  kicker: 'Legal',
  title: 'Privacy policy',
  updatedLabel: 'Last updated 12 December 2026',
  versionLabel: 'Version 3',
  intro: <String>[
    'This page explains how we protect your data and what we do with it.',
  ],
  summary: <String>[
    'We do not sell your data or share it for advertising.',
    'Photos and measurements are used only to prepare your order.',
    'You can ask us to delete your data at any time.',
  ],
  sections: <OmranLegalSection>[
    OmranLegalSection(
      title: 'The data we collect',
      lines: <String>[
        'When you create an account or order a design, we take only limited data from you: your name, mobile number, the address where the work will be carried out, and photos of the room or place you send.',
        '• Account data: your name, your mobile number, and your email if you enter it.',
        '• Order data: the rooms, measurements, photos, and the notes you write for the specialist.',
        '• Payment data: we do not keep card details. The transfer is made in your bank or wallet app, and we only see the transfer receipt.',
        '• Usage data: the pages you open inside the app, so we know what to fix.',
      ],
    ),
    OmranLegalSection(
      title: 'Why we use the data',
      lines: <String>[
        'Use is tied to the order itself. We do not sell data and we do not use it for third-party advertising.',
        '• Preparing the quote and the design, and reviewing them with you.',
        '• Delivery and installation, and following the stages with the installation team.',
        '• Warranty service after delivery, if you need a repair or a change.',
        '• Order notifications: quote confirmation, visit time, and delivery readiness.',
      ],
    ),
    OmranLegalSection(
      title: 'Who sees your data',
      lines: <String>[
        'The Omran team only, and only as much as each person needs for their work.',
        '• The survey engineer sees the address, the measurements and the photos.',
        '• The workshop sees the work order and the measurements, without your mobile number.',
        '• The messaging service delivers the notification, and does not use the number for anything else.',
      ],
      note: 'Your data is not shared with anyone for advertising or marketing.',
    ),
    OmranLegalSection(
      title: 'How long we keep it',
      lines: <String>[
        'We keep order data for the warranty period and delete it afterwards. We keep it because we need to go back to the measurements if a change is made.',
        'Photos are kept as a reference for the design, and you can ask us to delete them at any time after delivery.',
      ],
    ),
    OmranLegalSection(
      title: 'Your rights',
      lines: <String>[
        '• To know what data we hold about you.',
        '• To ask us to correct any wrong data, such as the address or the number.',
        '• To ask us to delete the photos or the account, and we carry out the deletion as soon as possible after confirmation.',
        '• To stop marketing notifications from the app settings.',
      ],
    ),
    OmranLegalSection(
      title: 'Cookies and the app',
      lines: <String>[
        'The app does not rely on cookies the way a browser does. We use simple local storage so you stay signed in and can open your order without entering your data every time.',
      ],
    ),
    OmranLegalSection(
      title: 'Data security',
      lines: <String>[
        'Data is stored encrypted, and access is limited by role: the people who see your data are the ones working on your order.',
        'If unauthorised access happens, we tell you what happened and what we did about it.',
      ],
    ),
    OmranLegalSection(
      title: 'Changes and contact',
      lines: <String>[
        'If we change anything in this policy, we update the date above and tell you in the app before the change takes effect.',
        'For any question about your data, message us on WhatsApp or from the My account page, Contact us.',
      ],
    ),
  ],
);

/// الشروط والأحكام — النسخة الإنجليزية.
const OmranLegalDoc kTermsDocEn = OmranLegalDoc(
  kicker: 'Legal',
  title: 'Terms and conditions',
  updatedLabel: 'Last updated 12 December 2026',
  versionLabel: 'Version 3',
  intro: <String>[
    'This page sets out the terms between you and Omran, from the order through to the warranty.',
  ],
  summary: <String>[
    'Payment is 40% on signing, 30% before manufacturing, 30% on delivery.',
    'The execution period is set in the contract according to the order.',
    'The warranty period is set in the contract according to the materials and the work.',
  ],
  sections: <OmranLegalSection>[
    OmranLegalSection(
      title: 'Definitions',
      lines: <String>[
        'Omran is the company that provides the furniture design and installation service. The customer is the person who places the order from the app. The order is the rooms and the work agreed in the approved quote.',
      ],
    ),
    OmranLegalSection(
      title: 'Scope of service',
      lines: <String>[
        'We design rooms, take measurements, manufacture and install. The service starts with an order in the app and ends with delivery and warranty.',
        '• Design follows a site survey, or clear photos and measurements.',
        '• Final measurements are confirmed at the survey, and the quote is adjusted if a measurement differs.',
      ],
    ),
    OmranLegalSection(
      title: 'Quote and price',
      lines: <String>[
        'The price in the quote is valid for the period written in it, and is reviewed after that. The price includes manufacturing and installation within the stated scope.',
        '• Anything added after the quote is approved is priced in a separate quote.',
        '• The price does not include transport if the place is outside the stated area.',
      ],
    ),
    OmranLegalSection(
      title: 'Payment',
      lines: <String>[
        'Payment is in 3 instalments: 40% on signing, 30% before manufacturing, 30% on delivery.',
        '• An instalment counts as paid once the transfer is confirmed.',
        '• We send a receipt for every instalment on WhatsApp.',
      ],
      note: 'No work starts before the first instalment is confirmed.',
    ),
    OmranLegalSection(
      title: 'Manufacturing and timing',
      lines: <String>[
        'The execution period is set in the contract according to the order.',
        '• Any delay in choosing materials or colours moves the date by the same period.',
        '• We tell you about any change to the date before it happens.',
      ],
    ),
    OmranLegalSection(
      title: 'Changes and cancellation',
      lines: <String>[
        '• Changes are free before manufacturing starts.',
        '• After manufacturing starts, a change is priced according to the work already done.',
        '• Cancellation before manufacturing returns everything paid.',
        '• Cancellation after manufacturing returns what was paid, less the cost of the work carried out.',
      ],
    ),
    OmranLegalSection(
      title: 'Warranty',
      lines: <String>[
        'The warranty period is set in the contract according to the materials and the work. It does not cover misuse, damp, or changes made by anyone other than us.',
        '• We agree the visit date with you after you report the defect.',
        '• Spare parts are available for the warranty period.',
      ],
    ),
    OmranLegalSection(
      title: 'Liability and settlement',
      lines: <String>[
        'Our liability is limited to the value of the order. Any dispute is settled amicably first, and if it is not settled it goes to the competent authority in Egypt.',
        'These terms are governed by the laws of the Arab Republic of Egypt.',
      ],
    ),
  ],
);
