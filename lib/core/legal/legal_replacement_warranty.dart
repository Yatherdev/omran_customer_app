import 'legal_doc.dart';

/// الوثيقة الثانية: سياسة الاستبدال والضمان. النص المعتمد، ممنوع أي تعديل فيه.
const LegalDoc legalReplacementWarrantyDoc = LegalDoc(
  intro: <String>[
    'توضح هذه السياسة ما يغطيه ضمان منتجات عمران، وما لا يغطيه، وكيف يقدم العميل مطالبة. الضمان جزء من عرض السعر والعقد، وتُذكر فيهما مدته ونطاقه.',
  ],
  sections: <LegalSection>[
    LegalSection(
      title: 'نطاق الضمان',
      lines: <String>[
        '• يغطي الضمان العيوب التي تظهر في القطع التي تصنعها الشركة بسبب الصناعة أو الخامات.',
        '• الضمان يشمل إصلاح العيب أو استبدال الجزء المعيب، وفق ما تقرره الشركة بعد المعاينة.',
      ],
    ),
    LegalSection(
      title: 'مدة الضمان',
      lines: <String>[
        '• تُحدَّد مدة الضمان لكل طلب في عرض السعر، بحسب الخامات المستخدمة في القطع، ولا توجد مدة موحدة لكل الطلبات.',
        '• قد لا يشمل الضمان خامات معينة، ويُذكر ذلك صريحًا في عرض السعر قبل اعتماده.',
        '• إذا اختلفت مدة الضمان بين قطع الطلب، تُذكر مدة كل قطعة على حدة في العرض.',
        '• تبدأ مدة الضمان من تاريخ التسليم المسجل في التطبيق.',
        '• الضمان يغطي عيوب الصناعة والخامات لمدة الضمان المذكورة في عرض السعر، ولا يغطي سوء الاستخدام أو التلف الناتج عن الاستعمال الخاطئ أو أي تعديلات تُجرى على المنتج من خارج شركتنا.',
      ],
    ),
    LegalSection(
      title: 'ما لا يغطيه الضمان',
      lines: <String>[
        '• سوء الاستخدام أو الاستعمال الخاطئ للقطعة، أو تحميلها أكثر من طاقتها.',
        '• التلف الذي يحدث بسبب العميل أو من ينوب عنه، مثل الكسر أو الخدش أو الحرق أو البلل.',
        '• أي تعديل أو تفكيك أو تركيب أو إصلاح يُجرى على القطع من خارج الشركة.',
        '• العيوب الطبيعية في الخشب، مثل اختلاف اتجاه العروق أو تفاوت اللون الطبيعي بين القطع، والانكماش أو التمدد الطبيعي الناتج عن تغير الرطوبة والحرارة.',
        '• التآكل الطبيعي مع الاستخدام، وتغير اللون بفعل الشمس أو الرطوبة أو المنظفات.',
        '• التلف الناتج عن وضع القطعة في مكان غير مناسب، أو تعرضها للماء أو الحرارة المباشرة.',
        '• النقل أو التركيب أو التخزين الذي يتم من غير الشركة.',
        '• الخامات التي ينص عرض السعر على استثنائها من الضمان.',
        '• العيوب الظاهرة التي لم يُبلَّغ عنها عند التسليم.',
      ],
    ),
    LegalSection(
      title: 'الاستبدال والإصلاح',
      lines: <String>[
        '• بعد المعاينة تحدد الشركة ما إذا كان العيب يُعالج بالإصلاح أو باستبدال الجزء المعيب.',
        '• الإصلاح أو الاستبدال يشمل الجزء المتأثر بالعيب، ولا يستلزم استبدال القطعة كاملة ما لم يكن العيب في هيكل القطعة.',
        '• يتم الإصلاح في ورشة الشركة أو في مكان التركيب، حسب ما تراه الشركة أنسب لحالة القطعة.',
        '• لا يشمل الضمان استرداد قيمة الطلب.',
        '• إذا تعذر الإصلاح والاستبدال، يُتفق مع العميل على حل بديل يُسجل في الطلب.',
      ],
    ),
    LegalSection(
      title: 'إجراءات المطالبة',
      lines: <String>[
        '• يقدم العميل المطالبة من داخل التطبيق من صفحة الطلب، أو على أرقام الهاتف المذكورة في آخر هذه السياسة.',
        '• يذكر العميل رقم الطلب ووصف العيب، ويُرفق صورًا توضحه.',
        '• ترد الشركة على المطالبة وتحدد موعد المعاينة.',
        '• تُرتَّب معاينة للقطعة بعد تسجيل المطالبة.',
        '• يُبلَّغ العميل بنتيجة المعاينة: إصلاح، أو استبدال، أو رفض مع بيان السبب.',
        '• يُنفذ الإصلاح أو الاستبدال في الموعد المتفق مع العميل.',
        '• تُغلق المطالبة عند تأكيد العميل أنها حُلَّت. وإذا لم يرد العميل بعد إبلاغه بنتيجة المعاينة، تُغلق المطالبة مع تسجيل ذلك في الطلب.',
      ],
    ),
    LegalSection(
      title: 'الضمان بعد الإصلاح أو الاستبدال',
      lines: <String>[
        '• لا تبدأ مدة ضمان جديدة بعد الإصلاح أو استبدال جزء. يستمر الضمان من تاريخ التسليم الأول حتى انتهاء المدة المذكورة في عرض السعر.',
        '• الجزء المستبدل يأخذ ما تبقى من مدة الضمان الأصلية.',
      ],
    ),
    LegalSection(
      title: 'سقوط الضمان عن الجزء المتأثر',
      lines: <String>[
        'يسقط الضمان عن الجزء الذي أُجري عليه تعديل أو إصلاح من خارج الشركة، أو الذي استُخدم استخدامًا مخالفًا لما هو مذكور في هذه السياسة، ويظل الضمان قائمًا على باقي أجزاء الطلب.',
      ],
    ),
    LegalSection(
      title: 'تعديل هذه السياسة',
      lines: <String>[
        '• يجوز للشركة تحديث هذه السياسة، وتُنشر النسخة الجديدة داخل التطبيق بتاريخ تحديثها.',
        '• تسري النسخة الجديدة على الطلبات التي تُعتمد بعد نشرها.',
        '• الطلب المعتمد يخضع للسياسة السارية وقت اعتماده، ويظل الضمان المذكور في عرضه كما هو.',
      ],
    ),
    legalContactSection,
  ],
);

/// سياسة الاستبدال والضمان — النسخة الإنجليزية.
const LegalDoc legalReplacementWarrantyDocEn = LegalDoc(
  intro: <String>[
    'This policy explains what the warranty on Omran products covers, what it does not cover, and how the customer makes a claim. The warranty is part of the quote and the contract, and both state its period and scope.',
  ],
  sections: <LegalSection>[
    LegalSection(
      title: 'What the warranty covers',
      lines: <String>[
        '• The warranty covers defects that appear in the pieces the company makes, caused by manufacturing or by materials.',
        '• The warranty covers repairing the defect or replacing the defective part, as the company decides after inspection.',
      ],
    ),
    LegalSection(
      title: 'Warranty period',
      lines: <String>[
        '• The warranty period is set for each order in the quote, according to the materials used in the pieces. There is no single period for all orders.',
        '• Some materials may be excluded from the warranty, and this is stated clearly in the quote before it is approved.',
        '• If the warranty period differs between pieces in one order, the period for each piece is stated separately in the quote.',
        '• The warranty period starts from the delivery date recorded in the app.',
        '• The warranty covers manufacturing and material defects for the period stated in the quote. It does not cover misuse, damage from wrong use, or any changes made to the product outside our company.',
      ],
    ),
    LegalSection(
      title: 'What the warranty does not cover',
      lines: <String>[
        '• Misuse or wrong use of the piece, or loading it beyond its capacity.',
        '• Damage caused by the customer or someone acting for them, such as breaking, scratching, burning or wetting.',
        '• Any change, dismantling, installation or repair carried out on the pieces outside the company.',
        '• Natural variation in wood, such as the direction of the grain or natural colour differences between pieces, and natural shrinkage or expansion caused by changes in humidity and temperature.',
        '• Normal wear with use, and colour change from sun, damp or cleaning products.',
        '• Damage from placing the piece in an unsuitable place, or exposing it to water or direct heat.',
        '• Transport, installation or storage carried out by anyone other than the company.',
        '• Materials the quote states are excluded from the warranty.',
        '• Visible defects that were not reported at delivery.',
      ],
    ),
    LegalSection(
      title: 'Replacement and repair',
      lines: <String>[
        '• After inspection, the company decides whether the defect is handled by repair or by replacing the defective part.',
        '• Repair or replacement covers the part affected by the defect, and does not require replacing the whole piece unless the defect is in the structure of the piece.',
        '• Repair is carried out in the company workshop or at the installation site, whichever the company sees as better for the piece.',
        '• The warranty does not include a refund of the order value.',
        '• If repair and replacement are not possible, an alternative is agreed with the customer and recorded in the order.',
      ],
    ),
    LegalSection(
      title: 'Making a claim',
      lines: <String>[
        '• The customer makes the claim in the app from the order page, or on the phone numbers at the end of this policy.',
        '• The customer gives the order number and a description of the defect, and attaches photos showing it.',
        '• The company answers the claim and sets the inspection date.',
        '• An inspection of the piece is arranged after the claim is recorded.',
        '• The customer is told the result of the inspection: repair, replacement, or rejection with the reason.',
        '• The repair or replacement is carried out on the date agreed with the customer.',
        '• The claim is closed when the customer confirms it is resolved. If the customer does not reply after being told the result of the inspection, the claim is closed and this is recorded in the order.',
      ],
    ),
    LegalSection(
      title: 'Warranty after repair or replacement',
      lines: <String>[
        '• A new warranty period does not start after a repair or the replacement of a part. The warranty continues from the first delivery date until the period stated in the quote ends.',
        '• A replaced part takes the remainder of the original warranty period.',
      ],
    ),
    LegalSection(
      title: 'Warranty lapse for the affected part',
      lines: <String>[
        'The warranty lapses for a part that has been changed or repaired outside the company, or used against what this policy states. The warranty stays in place for the rest of the order.',
      ],
    ),
    LegalSection(
      title: 'Changes to this policy',
      lines: <String>[
        '• The company may update this policy, and the new version is published in the app with its update date.',
        '• The new version applies to orders approved after it is published.',
        '• An approved order is subject to the policy in force when it was approved, and the warranty stated in its quote stays as it is.',
      ],
    ),
    legalContactSectionEn,
  ],
);
