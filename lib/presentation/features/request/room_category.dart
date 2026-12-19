// قسم الأوضة: مكان واحد بيحدد الـcategory_id اللي المسودة بتتحفظ بيه.
//
// المطابقة بالاسم الأول، وبعدها بمفتاح الأوضة (kRoomKeys)، وإلا مفيش قسم —
// والحفظ يتوقف برسالة بدل ما مسودة تتحفظ من غير قسم وتسقط بعدها بشاشتين.
import 'section_content.dart';

/// فهرس أقسام الكتالوج: اسم عربي → id، ومفتاح أوضة → id.
class CategoryIndex {
  CategoryIndex(Map<String, String> idByName) : _byName = _clean(idByName) {
    _byKey = <String, String>{};
    for (final entry in _byName.entries) {
      final key = _norm(roomKeyFor(entry.key));
      _byKey.putIfAbsent(key, () => entry.value);
    }
  }

  final Map<String, String> _byName;
  late final Map<String, String> _byKey;

  static Map<String, String> _clean(Map<String, String> raw) => <String, String>{
        for (final e in raw.entries)
          if (e.key.trim().isNotEmpty && e.value.trim().isNotEmpty)
            _norm(e.key): e.value.trim(),
      };

  /// تطبيع الاسم العربي: الهمزات والألف المقصورة والتاء المربوطة والتشكيل
  /// والتطويل والمسافات — كلها فروق كتابة مش فروق معنى، فمش المفروض تخلي
  /// القسم «غير متاح».
  static String _norm(String s) => s
      .replaceAll(RegExp('[\u064B-\u0652\u0670\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  bool get isEmpty => _byName.isEmpty;

  /// id القسم للأوضة دي، أو null لو مفيش مطابقة بالاسم ولا بالمفتاح.
  String? idFor(String nameAr, {String? roomKey}) {
    final byName = _byName[_norm(nameAr)];
    if (byName != null) return byName;
    final rawKey = (roomKey == null || roomKey.trim().isEmpty)
        ? nameAr.trim()
        : roomKey.trim();
    final byKey = _byKey[_norm(roomKeyFor(rawKey))];
    if (byKey != null) return byKey;
    return _byKey[_norm(rawKey)];
  }
}
