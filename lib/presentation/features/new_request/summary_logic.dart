import '../../../core/formatters.dart';
import '../../../core/count_forms.dart';
import '../../../data/models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../data/journey_flow_questions.dart';
import '../../../data/section_questions.dart';
import 'journey_controller.dart';
import 'section_content.dart';
import 'section_localization.dart';

/// ملخص «راجع طلبك»: النصوص اللي بتتلخص من المسودة للعرض.
/// دوال نقية — مفيهاش context ولا ref — عشان تفضل سهلة الاختبار.

const Map<String, String> _levelLabels = {
  'economy': 'اقتصادي',
  'balanced': 'متوازن',
  'premium': 'فاخر',
};

/// One line per room: how many measurements were filled, which needs were
/// picked, and the style/level/door answers. Nothing here is a price.
String roomDetailSummary(AppLocalizations l10n, RoomDraft room) {
  final isArabic = l10n.localeName != 'en';
  // الأجوبة جاية من الداتابيز بالعربي، واللي بيتعرض هو اللي في خرايط الترجمة.
  String label(String arabic) => isArabic ? arabic : englishLabel(arabic);
  final parts = <String>[
    l10n.countMeasurements(
        room.fields.length, AppFormats.of(l10n.localeName)),
    if ((room.style ?? '').isNotEmpty) label(room.style!),
    if (_levelLabels[room.level] != null) label(_levelLabels[room.level]!),
    if ((room.doors ?? '').isNotEmpty) l10n.doorOpening,
    room.needs.isEmpty
        ? l10n.noNeedsPicked
        : <String>[for (final n in room.needs) label(n)].join(' · '),
  ];
  return parts.join(' · ');
}

/// سطر «الإجابات»: كل اللي العميل اختاره، بالترتيب اللي اتسأل بيه.
/// الأسئلة القديمة (الطراز/فئة الخامة/الاحتياجات) من حقولها، والجديدة من
/// مفاتيح الكتالوج — والاتنين بيتعرضوا بنفس الشكل.
String answersSummary(AppLocalizations l10n, RoomDraft room) {
  final isArabic = l10n.localeName != 'en';
  String label(String arabic) => isArabic ? arabic : englishLabel(arabic);
  String optionLabel(String key) {
    for (final q in <FlowQuestion>[
      kStyleQuestion,
      kLevelQuestion,
      kWorkTypeQuestion,
      kLookQuestion,
      kGlossQuestion,
      kTopCabinetsQuestion,
      kCountertopQuestion,
      kDoorsQuestion,
      kAppliancesExistQuestion,
      kAppliancesQuestion,
    ]) {
      final o = q.optionFor(key);
      if (o != null) return label(o.labelAr);
    }
    return label(key);
  }

  final parts = <String>[
    if ((room.style ?? '').isNotEmpty) label(room.style!),
    if ((room.level ?? '').isNotEmpty) label(room.level!),
    for (final key in <String>[
      'room.work_type',
      'room.finish_look',
      'room.gloss',
      'room.top_cabinets',
      'room.countertop',
    ])
      for (final k in room.answer(key)) optionLabel(k),
    if ((room.doors ?? '').isNotEmpty) label(room.doors!),
    for (final n in room.needs) label(n),
    for (final k in room.answer('room.appliances_exist')) optionLabel(k),
    for (final k in room.answer('room.appliances')) optionLabel(k),
    if ((room.chairs ?? '').isNotEmpty) '${room.chairs} ${label('عدد الكراسي')}',
  ];
  return parts.isEmpty ? l10n.noAnswersYet : parts.join(' · ');
}

/// سطر «المقاسات»: كل مقاس باسمه وقيمته. المراجعة آخر مكان بيشوف فيه
/// العميل أرقامه قبل ما يرسل، فمينفعش يتقاله «٤ مقاسات» من غير الأرقام.
String measurementsSummary(AppLocalizations l10n, RoomDraft room) {
  final f = AppFormats.of(l10n.localeName);
  final shape = room.answer('room.kitchen_shape');
  final name = room.nameAr.trim();
  // نفس تعريفات الحقول اللي شاشة المقاسات بتبني عليها، عشان الاسم هنا
  // يبقى هو الاسم اللي العميل شافه وهو بيكتب.
  final defs = <String, RoomFieldDef>{
    for (final d in (name == kKitchenRoom
        ? kitchenSizeFields(shape.isEmpty ? kShapeStraight : shape.first)
        : fieldsForRoom(name)))
      d.key: d,
  };
  final parts = <String>[
    for (final e in room.fields.entries)
      if (!kRemovedMeasurementFields.contains(e.key))
        if (e.value is Map && (e.value as Map)['value_cm'] != null)
          '${fieldLabel(l10n, e.key, defs[e.key]?.label ?? e.key)}: '
              '${f.digits('${(e.value as Map)['value_cm']}')} ${l10n.cmUnit}',
  ];
  if (parts.isEmpty) return l10n.notSet;
  return parts.join(' · ');
}

/// ميعاد الشغل بالعربي، أو null لو العميل ما اختارش.
String? finishTimeLabel(AppLocalizations l10n, String? key) => switch (key) {
      'within_month' => l10n.finishTimeWithinMonth,
      'one_to_three' => l10n.finishTimeOneToThree,
      'more_than_three' => l10n.finishTimeMoreThanThree,
      'undecided' => l10n.finishTimeUndecided,
      _ => null,
    };

/// سطر «ملاحظاتك»: ملاحظات الأوض زي ما العميل كتبها، أو «مفيش ملاحظات».
/// الملاحظات بقت على كل أوضة، فالسطر بيجمعهم بدل ما يقرا حقل قديم
/// مبقاش حد بيكتبه.
String notesSummary(AppLocalizations l10n, List<RoomDraft> rooms) {
  final notes = <String>[
    for (final room in rooms)
      if (room.notes.trim().isNotEmpty) room.notes.trim(),
  ];
  if (notes.isEmpty) return l10n.noNotes;
  // الملاحظة بتتعرض كاملة: العميل بيراجع اللي كتبه قبل ما يرسل، فالقص
  // بيخفيله جزء من كلامه.
  return notes.join(' · ');
}

/// الأوضة اللي «+» في شريط الصور بيفتح كاميرتها: الأوضة اللي آخر صورة
/// لها، ولو مفيش صور أو مفيش أوض، أوضة ٠. الشريط نفسه واحد زي التصميم.
int photoRoomIndex(List<RoomDraft> rooms, List<RequestPhoto> photos) {
  if (photos.isEmpty || rooms.isEmpty) return 0;
  final last = photos.last.roomIndex;
  return last < 0 || last >= rooms.length ? 0 : last;
}

/// سطر الميزانية: الشريحة أو المبلغ اللي العميل كتبه.
String budgetSummary(AppLocalizations l10n, ProjectDraft project) {
  final isArabic = l10n.localeName != 'en';
  final f = AppFormats.of(l10n.localeName);
  final parts = <String>[];
  final band = project.budgetBand;
  if (band != 'undecided') {
    for (final b in kBudgets) {
      if (b.key == band) parts.add(isArabic ? b.label : englishLabel(b.label));
    }
  }
  final min = project.budgetMin;
  final max = project.budgetMax;
  if (min is num || max is num) {
    parts.add(l10n.budgetFromTo(
      min != null ? f.digits(min) : '—',
      max != null ? f.digits(max) : '—',
    ));
  }
  return parts.isEmpty ? l10n.notSet : parts.join(' · ');
}
