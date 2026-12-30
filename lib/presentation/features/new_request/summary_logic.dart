import '../../../core/formatters.dart';
import '../../../core/count_forms.dart';
import '../../../data/models.dart';
import '../../../l10n/app_localizations.dart';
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

/// سطر «ملاحظاتك»: ملاحظات الأوض زي ما العميل كتبها، أو «مفيش ملاحظات».
/// الملاحظات بقت على كل أوضة، فالسطر بيجمعهم بدل ما يقرا حقل قديم
/// مبقاش حد بيكتبه.
String notesSummary(AppLocalizations l10n, List<RoomDraft> rooms) {
  final notes = <String>[
    for (final room in rooms)
      if (room.notes.trim().isNotEmpty) room.notes.trim(),
  ];
  if (notes.isEmpty) return l10n.noNotes;
  final text = notes.join(' · ');
  return text.length <= 80 ? text : '${text.substring(0, 80)}…';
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
