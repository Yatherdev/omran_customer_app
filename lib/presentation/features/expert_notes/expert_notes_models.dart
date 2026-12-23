// موديلات «ملاحظات الخبير»: ملاحظة واحدة، دبوس على الصورة،
// ومجموعة ملاحظات الصورة الواحدة. بيانات نقية من غير widgets.

/// ملاحظة خبير واحدة.
class OmranExpertNote {
  const OmranExpertNote({
    required this.id,
    required this.title,
    required this.meta,
    required this.body,
    this.reply,
  });

  final String id;

  /// عنوان الحائط أو العنصر، مثل «الحائط الشمال».
  final String title;

  /// «أوضة ١ · صورة ٢».
  final String meta;
  final String body;
  final String? reply;

  bool get hasReply => (reply ?? '').trim().isNotEmpty;
}

/// دبوس على الصورة: رقم الملاحظة وموضعها نسبة من مقاس الصورة (٠ لـ ١).
class OmranNotePin {
  const OmranNotePin({
    required this.number,
    required this.dx,
    required this.dy,
  });

  final int number;
  final double dx;
  final double dy;
}

/// ملاحظات صورة واحدة. كل صورة في الطلب ليها مجموعتها.
class OmranPhotoNotes {
  const OmranPhotoNotes({
    required this.index,
    required this.imageUrl,
    required this.notes,
    this.label = 'صورة',
    this.emptyLabel = 'مفيش ملاحظات',
    this.pins = const <OmranNotePin>[],
    this.selectedNote,
  });

  /// ترتيب الصورة في الطلب (١، ٢، ٣…).
  final int index;
  final String imageUrl;
  final List<OmranExpertNote> notes;

  /// «صورة» — بيتكتب قبل الرقم.
  final String label;
  final String emptyLabel;

  /// مواضع الملاحظات على الصورة. فاضية = الصورة من غير دبابيس.
  final List<OmranNotePin> pins;

  /// رقم الملاحظة المختارة (index من ٠) — دبوسها بيبان مميّز.
  final int? selectedNote;

  bool get isEmpty => notes.isEmpty;
}
