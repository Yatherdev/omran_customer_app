/// Arabic values that come from the database, or that the app uses as keys,
/// and the label to show for them in each language.
///
/// Arabic stays the key everywhere: the value stored in the database, the map
/// key and the field value never change. This file is the only place that
/// knows what to show instead. Adding a value later is one line here.
///
/// The room names already had their own file (`room_localization.dart`); this
/// one covers everything else the request flow asks about.
library;

import '../../../l10n/app_localizations.dart';

/// Section name, by the stable section id (kitchen, dressing, …).
const Map<String, String> kSectionTitleEn = <String, String>{
  'kitchen': 'Kitchen',
  'dressing': 'Dressing room',
  'bedroom': 'Bedroom',
  'kids': "Kids' room",
  'sofa': 'Sofa or salon set',
  'dining': 'Dining room',
  'tv': 'TV unit',
  'other': 'Other',
};

/// The line under the section name on its card.
const Map<String, String> kSectionCaptionEn = <String, String>{
  'kitchen': 'Made to fit your space',
  'dressing': 'Storage that suits you',
  'bedroom': 'Comfort starts here',
  'kids': 'A room that grows with them',
  'sofa': 'Seating that suits your space',
  'dining': 'Room to gather',
  'tv': 'Completes the room',
  'other': 'Your idea starts here',
};

/// Every other Arabic label the flow shows: measurement fields, the team's
/// questions, styles, levels, storage, appliances, door types, priorities,
/// budget bands and place states. Keyed by the Arabic value itself.
const Map<String, String> kArabicLabelEn = <String, String>{
  // Measurement fields.
  'مقاس المرتبة': 'Mattress size',
  'ارتفاع السقف': 'Ceiling height',
  'عرض الحائط': 'Wall width',
  'طول الدولاب': 'Wardrobe length',
  'عمق الدولاب': 'Wardrobe depth',
  'عمق التخزين': 'Storage depth',
  'مقاس السرير': 'Bed size',
  'مساحة الحوائط': 'Wall area',
  'المساحة اللازمة': 'Space needed',
  'طول الطربيزة': 'Table length',
  'عرض الطربيزة': 'Table width',
  'مساحة الحركة': 'Walking space',
  'عرض وحدة التليفزيون': 'TV unit width',
  'العمق': 'Depth',
  'الارتفاع': 'Height',
  'الحوائط': 'Walls',
  'الرخام': 'Marble',
  'طول الغرفة': 'Room length',
  'عرض الغرفة': 'Room width',
  'طول الحائط': 'Wall length',
  'العمق المتاح': 'Available depth',
  'من الجدار للجدار': 'Wall to wall',
  'العرض اللي السرير هيتحط فيه': 'The width the bed goes into',
  'أطول حائط في الأوضة': 'The longest wall in the room',
  'من الحائط لأول حاجة قدامه':
      'From the wall to the first thing in front of it',
  'بعد التشطيب': 'After finishing',
  // What the team will ask about.
  'أسئلة الفريق: الحوض والشفاط، وقطع البوتاجاز والتفاصيل اللي مش باينة في الصور':
      'Team questions: the sink and the extractor, the stove parts, and the details the photos do not show',
  'أسئلة الفريق: قطع الدريسنج والكراسي، وموضع المرايا':
      'Team questions: the dressing pieces and chairs, and where the mirrors go',
  'أسئلة الفريق: سرير بدورين؟ مساحة التسريحة؟ وموضع النوافذ':
      'Team questions: a bunk bed? room for a vanity? and where the windows are',
  'أسئلة الفريق: سرير بدورين؟ مكتب دراسة؟ وتخزين تحت السرير؟':
      'Team questions: a bunk bed? a study desk? storage under the bed?',
  'أسئلة الفريق: ركنة ولا أنتريه؟ وعدد الكراسي':
      'Team questions: a corner sofa or a salon set? and the number of chairs',
  'أسئلة الفريق: تفاصيل الطاولة وموضع الكراسي':
      'Team questions: the table details and where the chairs go',
  'أسئلة الفريق: ارتفاع التليفزيون ومكان الكابلات':
      'Team questions: the TV height and where the cables go',
  'أسئلة الفريق: تفاصيل الأوضة والقطع اللي مش باينة في الصور':
      'Team questions: the room details and the pieces the photos do not show',
  // Needs and options.
  'جزيرة وسطية': 'Kitchen island',
  'بار': 'Breakfast bar',
  'تخزين إضافي': 'Extra storage',
  'أجهزة مدمجة': 'Built-in appliances',
  'إضاءة تحت الدولاب': 'Under-cabinet lighting',
  'مرايا': 'Mirrors',
  'تسريحة': 'Vanity',
  'إضاءة': 'Lighting',
  'سرير بدورين': 'Bunk bed',
  'مكتب دراسة': 'Study desk',
  'تخزين تحت السرير': 'Storage under the bed',
  'رفوف مثبتة': 'Fixed shelves',
  'ركنة': 'Corner sofa',
  'أنتريه': 'Salon set',
  'طاولة صغيرة': 'Side table',
  'تخزين تحت الكنب': 'Storage under the sofa',
  'عدد الكراسي': 'Number of chairs',
  'تخزين أطباق': 'Dish storage',
  'تمديد': 'Extension',
  'مساحة للمرآة والتسريحة': 'Space for a mirror and a vanity',
  'إضاءة وتشطيب': 'Lighting and finishing',
  'تخزين': 'Storage',
  'شكل الأبواب': 'Door style',
  'سهولة التنظيف': 'Easy to clean',
  'دريسنج مفتوح': 'Open dressing',
  // Priorities.
  'أعلى جودة': 'Highest quality',
  'أفضل استغلال للمساحة': 'Best use of the space',
  'أنيق وعصري': 'Stylish and modern',
  'أقل تكلفة': 'Lowest cost',
  'سهل التنظيف': 'Easy to clean',
  // Budget bands.
  'أقل تكلفة ممكنة': 'As low as possible',
  'متوسطة': 'Medium',
  'مستعد أدفع مقابل جودة أعلى': 'I will pay for better quality',
  'لسه مش محدد': 'Not decided yet',
  // Door types.
  'باب بيفتح على الحائط': 'Hinged door',
  'مفصلي، بيفتح للبرة فمحتاج مساحة فتح قدامه.':
      'Hinged, opens outwards, so it needs clearance in front of it.',
  'سحّاب': 'Sliding',
  'بيوفر المساحة اللي قدام الدولاب. محتاج عرض الحائط كامل.':
      'Saves the space in front of the wardrobe. Needs the full wall width.',
  'مفتوح من غير أبواب': 'Open, with no doors',
  'رفوف مفتوحة، أسهل في الوصول وأصعب في التنضيف.':
      'Open shelves, easier to reach and harder to clean.',
  'مش متأكد · انصحوني': 'Not sure · advise me',
  'الخبير بيشوف المكان ويقول الأنسب.':
      'The expert sees the place and recommends what fits.',
  'سحاب جرار': 'Sliding',
  'مفصلي': 'Hinged',
  // Styles, levels, storage, appliances.
  'مودرن': 'Modern',
  'كلاسيك': 'Classic',
  'مش متأكد': 'Not sure',
  'اقتصادي': 'Economy',
  'متوازن': 'Balanced',
  'فاخر': 'Premium',
  'رشّح لي': 'Recommend one',
  'أدراج': 'Drawers',
  'ضلف': 'Doors',
  'بوتاجاز': 'Stove',
  'فرن': 'Oven',
  'شفاط': 'Extractor',
  'تلاجة': 'Fridge',
  'غسالة أطباق': 'Dishwasher',
  // الخطوات الجديدة وأسئلتها.
  'الصور والمكان': 'Photos and the place',
  'الطراز والخامات': 'Style and materials',
  'الاستخدام والأجهزة': 'Use and appliances',
  'الملاحظات وميعاد الشغل': 'Notes and timing',
  // اختيارات الطراز والخامات.
  'كبس ودهان': 'Pressed and painted',
  'كونتر': 'Blockboard',
  'لون سادة': 'Solid colour',
  'خشابي': 'Wood grain',
  'لامع': 'Glossy',
  'مطفي': 'Matte',
  'نص لمعة': 'Semi-gloss',
  'لحد السقف': 'Up to the ceiling',
  'عادي': 'Standard',
  'من غير': 'None',
  'رخام': 'Marble',
  'جرانيت': 'Granite',
  'كوارتز': 'Quartz',
  'عالية': 'High',
  // الاستخدام والأجهزة.
  'نعم موجودة': 'Yes, I have them',
  'لأ لسه': 'No, not yet',
  'فرن بلت إن': 'Built-in oven',
  'ميكروويف بلت إن': 'Built-in microwave',
  'ثلاجة': 'Fridge',
  'ديب فريزر': 'Chest freezer',
  'حوض': 'Sink',
  'سخان صغير تحت الحوض': 'Small under-sink heater',
  'فلتر مياه': 'Water filter',
  'غسالة ملابس': 'Washing machine',
  // المقاسات.
  'طول الجدار': 'Wall length',
  'الجدار الأول': 'Wall one',
  'الجدار التاني': 'Wall two',
  'الجدار التالت': 'Wall three',
  
  'شكل الخامة': 'Material finish',
  'الدولاب العلوي': 'Upper cabinet',
  'الرخام · العرض': 'Marble width',
  'الرخام · الطول': 'Marble length',
  'جدار واحد': 'One wall',
  'حرف L': 'L shape',
  'حرف U': 'U shape',
  'أقصى عمق للوحدة': 'Deepest cabinet depth',
  // Step names, as the flow's own list holds them.
  'اختيار النوع': 'Choose the type',
  'الصور': 'Photos',
  'ملاحظات الصور': 'Photo notes',
  'المكان': 'The place',
  'الأسئلة': 'Questions',
  'المقاسات': 'Measurements',
  'الملاحظات': 'Notes',
  'الأولويات والميزانية': 'Priorities and budget',
  'المراجعة': 'Review',
  // Where the room is up to.
  'جاهز للتصنيع': 'Ready for manufacturing',
  'لسه تحت التشطيب': 'Still being finished',
  'تحت الإنشاء': 'Under construction',
  'تصميم بس': 'Design only',
};

/// The English label for an Arabic value, or the value itself when there is
/// none yet. Returning the Arabic value is deliberate: an unmapped value shows
/// up as Arabic in English mode instead of disappearing.
String englishLabel(String arabic) => kArabicLabelEn[arabic] ?? arabic;

/// Same, for a whole list.
List<String> englishLabels(Iterable<String> arabic) => <String>[
  for (final v in arabic) englishLabel(v),
];

/// Section name for display. Arabic stays the key: the id picks the English
/// name, and the stored Arabic name is the fallback when a section is added
/// to the database before it is added here.
String localizedSectionName({
  required String sectionId,
  required String nameAr,
  required bool isArabic,
}) {
  if (isArabic) return nameAr;
  return kSectionTitleEn[sectionId] ?? kArabicLabelEn[nameAr] ?? nameAr;
}

/// اسم المقاس للعرض: العربي هو اللي في تعريف الحقل، والإنجليزي من خريطة
/// الترجمة أو من نصوص التطبيق. مصدر واحد لشاشة المقاسات وصفحة المراجعة،
/// فمفيش مكان بيعرض الاسم بشكل مختلف عن التاني.
String fieldLabel(AppLocalizations l10n, String key, String arabicLabel) {
  if (l10n.localeName != 'en') return arabicLabel;
  return switch (key) {
    // أسماء الجدران بتتغير مع شكل المطبخ، فبنترجم النص نفسه.
    'wall_1' || 'wall_2' || 'wall_3' => englishLabel(arabicLabel),
    'room_length' => l10n.measurementRoomLength,
    'room_width' => l10n.measurementRoomWidth,
    'wall_length' => l10n.measurementWallLength,
    'depth' || 'العمق' => l10n.measurementDepth,
    'ceiling' || 'ارتفاع السقف' => l10n.measurementCeilingHeight,
    'مقاس المرتبة' => l10n.measurementMattressSize,
    'عرض الحائط' => l10n.measurementWallWidth,
    'طول الدولاب' => l10n.measurementWardrobeLength,
    'عمق الدولاب' => l10n.measurementWardrobeDepth,
    'عمق التخزين' => l10n.measurementStorageDepth,
    'مقاس السرير' => l10n.measurementBedSize,
    'مساحة الحوائط' => l10n.measurementWallArea,
    'المساحة اللازمة' => l10n.measurementRequiredSpace,
    'طول الطربيزة' => l10n.measurementTableLength,
    'عرض الطربيزة' => l10n.measurementTableWidth,
    'مساحة الحركة' => l10n.measurementClearance,
    'عرض وحدة التليفزيون' => l10n.measurementTvUnitWidth,
    'الارتفاع' => l10n.measurementHeight,
    'الحوائط' => l10n.measurementWalls,
    'الرخام' => l10n.measurementCountertop,
    _ => englishLabel(arabicLabel),
  };
}
