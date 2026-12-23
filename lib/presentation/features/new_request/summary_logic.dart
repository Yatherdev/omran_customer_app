import '../../../core/formatters.dart';
import '../../../data/models.dart';
import 'journey_controller.dart';
import 'section_content.dart';

/// ملخص «راجع طلبك»: النصوص اللي بتتلخص من المسودة للعرض.
/// دوال نقية — مفيهاش context ولا ref — عشان تفضل سهلة الاختبار.

const Map<String, String> _levelLabels = {
  'economy': 'اقتصادي',
  'balanced': 'متوازن',
  'premium': 'فاخر',
};

/// One line per room: how many measurements were filled, which needs were
/// picked, and the style/level/door answers. Nothing here is a price.
String roomDetailSummary(RoomDraft room) {
  final parts = <String>[
    '${arDigits(room.fields.length)} مقاسات',
    if ((room.style ?? '').isNotEmpty) room.style!,
    if (_levelLabels[room.level] != null) _levelLabels[room.level]!,
    if ((room.doors ?? '').isNotEmpty) 'فتح أبواب',
    room.needs.isEmpty ? 'مفيش احتياجات متحددة' : room.needs.join(' · '),
  ];
  return parts.join(' · ');
}

/// سطر «ملاحظاتك»: ملاحظات الأوض زي ما العميل كتبها، أو «مفيش ملاحظات».
/// الملاحظات بقت على كل أوضة، فالسطر بيجمعهم بدل ما يقرا حقل قديم
/// مبقاش حد بيكتبه.
String notesSummary(List<RoomDraft> rooms) {
  final notes = <String>[
    for (final room in rooms)
      if (room.notes.trim().isNotEmpty) room.notes.trim(),
  ];
  if (notes.isEmpty) return 'مفيش ملاحظات';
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
String budgetSummary(ProjectDraft project) {
  final parts = <String>[];
  final band = project.budgetBand;
  if (band != 'undecided') {
    for (final b in kBudgets) {
      if (b.key == band) parts.add(b.label);
    }
  }
  final min = project.budgetMin;
  final max = project.budgetMax;
  if (min is num || max is num) {
    parts.add(
      'من ${min != null ? arDigits(min) : '—'} إلى ${max != null ? arDigits(max) : '—'}',
    );
  }
  return parts.isEmpty ? 'مش متحدد' : parts.join(' · ');
}
