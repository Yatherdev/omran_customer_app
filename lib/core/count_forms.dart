/// صيغ العدد: المالك الوحيد لاختيار الصيغة اللي تطلع للعميل.
///
/// العربي فيه ست حالات (صفر، واحد، مثنى، ٣-١٠، ١١-٩٩، ١٠٠+) والنصوص كلها في
/// الـARB مش هنا. الإنجليزي حالتين بس: مفرد وباقي. الشاشات بتنادي الدوال دي
/// وخلاص، فمفيش `if (n == 1)` في أي widget ومفيش رقم بيتطبع من غير AppFormats.
///
/// القاعدة زي CLDR: الصفر لوحده، الواحد لوحده، المثنى لوحده، وبعد كده الباقي
/// على `n % 100` — عشان ١٠٠ تطلع «١٠٠ بند» زي ما اتوافق عليه، و١٠٣ تطلع
/// «١٠٣ بنود» لأنها فعلاً جمع قلة.
library;

import '../l10n/app_localizations.dart';
import 'formatters.dart';

enum ArCountForm { zero, one, two, few, many, rest }

ArCountForm arCountFormOf(int n) {
  if (n == 0) return ArCountForm.zero;
  if (n == 1) return ArCountForm.one;
  if (n == 2) return ArCountForm.two;
  final r = n % 100;
  if (r >= 3 && r <= 10) return ArCountForm.few;
  if (r >= 11 && r <= 99) return ArCountForm.many;
  return ArCountForm.rest;
}

extension OmranCountForms on AppLocalizations {
  /// {count} مقاسات
  String countMeasurements(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? measurementsCountOne : measurementsCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => measurementsCountZero(d),
      ArCountForm.one => measurementsCountOne,
      ArCountForm.two => measurementsCountTwo(d),
      ArCountForm.few => measurementsCountFew(d),
      ArCountForm.many => measurementsCountMany(d),
      ArCountForm.rest => measurementsCountRest(d),
    };
  }

  /// {count} بنود
  String countItems(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? itemsCountOne : itemsCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => itemsCountZero(d),
      ArCountForm.one => itemsCountOne,
      ArCountForm.two => itemsCountTwo(d),
      ArCountForm.few => itemsCountFew(d),
      ArCountForm.many => itemsCountMany(d),
      ArCountForm.rest => itemsCountRest(d),
    };
  }

  /// {count} ملاحظات
  String countNotes(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? notesCountOne : notesCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => notesCountZero(d),
      ArCountForm.one => notesCountOne,
      ArCountForm.two => notesCountTwo(d),
      ArCountForm.few => notesCountFew(d),
      ArCountForm.many => notesCountMany(d),
      ArCountForm.rest => notesCountRest(d),
    };
  }

  /// {n} ملاحظات — ملاحظات الخبير
  String countExpertNotes(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? expertNotesCountOne : expertNotesCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => expertNotesCountZero(d),
      ArCountForm.one => expertNotesCountOne,
      ArCountForm.two => expertNotesCountTwo(d),
      ArCountForm.few => expertNotesCountFew(d),
      ArCountForm.many => expertNotesCountMany(d),
      ArCountForm.rest => expertNotesCountRest(d),
    };
  }

  /// {count} صورة — صور مرحلة الإنتاج
  String countProdStagePhotos(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? prodStagePhotosOne : prodStagePhotos(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => prodStagePhotosZero(d),
      ArCountForm.one => prodStagePhotosOne,
      ArCountForm.two => prodStagePhotosTwo(d),
      ArCountForm.few => prodStagePhotosFew(d),
      ArCountForm.many => prodStagePhotosMany(d),
      ArCountForm.rest => prodStagePhotosRest(d),
    };
  }

  /// {count} صور — سطر عدد الصور
  String countPhotosValue(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? photosCountValueOne : photosCountValue(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => photosCountValueZero(d),
      ArCountForm.one => photosCountValueOne,
      ArCountForm.two => photosCountValueTwo(d),
      ArCountForm.few => photosCountValueFew(d),
      ArCountForm.many => photosCountValueMany(d),
      ArCountForm.rest => photosCountValueRest(d),
    };
  }

  /// إضافة {count} صور — الصفر مستحيل: الإضافة بتتعرض لما فيه صور مضافة.
  String countAddPhotos(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? addPhotosCountOne : addPhotosCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => addPhotosCountFew(d),
      ArCountForm.one => addPhotosCountOne,
      ArCountForm.two => addPhotosCountTwo(d),
      ArCountForm.few => addPhotosCountFew(d),
      ArCountForm.many => addPhotosCountMany(d),
      ArCountForm.rest => addPhotosCountRest(d),
    };
  }

  /// الحد {count} صور للمكان — الصفر مستحيل: الرسالة بتطلع لما الحد اتعدّى.
  String countPhotoLimitPlace(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? photoLimitPlaceOne : photoLimitPlace(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => photoLimitPlaceFew(d),
      ArCountForm.one => photoLimitPlaceOne,
      ArCountForm.two => photoLimitPlaceTwo(d),
      ArCountForm.few => photoLimitPlaceFew(d),
      ArCountForm.many => photoLimitPlaceMany(d),
      ArCountForm.rest => photoLimitPlaceRest(d),
    };
  }

  /// الحد {count} صور للمكان. — بنقطة، نسخة بلوك صور المكان.
  String countSpacePhotoLimit(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? spacePhotoLimitOne : spacePhotoLimit(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => spacePhotoLimitFew(d),
      ArCountForm.one => spacePhotoLimitOne,
      ArCountForm.two => spacePhotoLimitTwo(d),
      ArCountForm.few => spacePhotoLimitFew(d),
      ArCountForm.many => spacePhotoLimitMany(d),
      ArCountForm.rest => spacePhotoLimitRest(d),
    };
  }

  /// الحد {count} صور للطلب — الصفر مستحيل.
  String countPhotoLimitRequest(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? photoLimitRequestOne : photoLimitRequest(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => photoLimitRequestFew(d),
      ArCountForm.one => photoLimitRequestOne,
      ArCountForm.two => photoLimitRequestTwo(d),
      ArCountForm.few => photoLimitRequestFew(d),
      ArCountForm.many => photoLimitRequestMany(d),
      ArCountForm.rest => photoLimitRequestRest(d),
    };
  }

  /// {count} قطعة — جمع
  String countPieces(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? piecesLabelOne : piecesLabel(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => piecesLabelZero(d),
      ArCountForm.one => piecesLabelOne,
      ArCountForm.two => piecesLabelTwo(d),
      ArCountForm.few => piecesLabelFew(d),
      ArCountForm.many => piecesLabelMany(d),
      ArCountForm.rest => piecesLabelRest(d),
    };
  }

  /// {count} قطعة — مفرد إنجليزي مختلف عن الجمع
  String countPiece(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? pieceLabelOne(d) : pieceLabel(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => pieceLabelZero(d),
      ArCountForm.one => pieceLabelOne(d),
      ArCountForm.two => pieceLabelTwo(d),
      ArCountForm.few => pieceLabelFew(d),
      ArCountForm.many => pieceLabelMany(d),
      ArCountForm.rest => pieceLabelRest(d),
    };
  }

  /// {count} بندًا — بنود العقد
  String countClauses(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? clausesCountOne : clausesCount(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => clausesCountZero(d),
      ArCountForm.one => clausesCountOne,
      ArCountForm.two => clausesCountTwo(d),
      ArCountForm.few => clausesCountFew(d),
      ArCountForm.many => clausesCountMany(d),
      ArCountForm.rest => clausesCountRest(d),
    };
  }

  /// {total} ضمانات، {active} سارية
  String countWarranties(int total, int active, AppFormats f) {
    final t = f.digits(total);
    final a = f.digits(active);
    if (!f.isArabic) {
      return total == 1
          ? warrantiesCountOne(a)
          : warrantiesCount(a, t);
    }
    return switch (arCountFormOf(total)) {
      ArCountForm.zero => warrantiesCountZero(a, t),
      ArCountForm.one => warrantiesCountOne(a),
      ArCountForm.two => warrantiesCountTwo(a, t),
      ArCountForm.few => warrantiesCountFew(a, t),
      ArCountForm.many => warrantiesCountMany(a, t),
      ArCountForm.rest => warrantiesCountRest(a, t),
    };
  }

  /// {count} عروض — عنوان قائمة العروض
  String countQuoteOffers(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? quoteCountLabelOne : quoteCountLabel(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => quoteCountLabelZero(d),
      ArCountForm.one => quoteCountLabelOne,
      ArCountForm.two => quoteCountLabelTwo(d),
      ArCountForm.few => quoteCountLabelFew(d),
      ArCountForm.many => quoteCountLabelMany(d),
      ArCountForm.rest => quoteCountLabelRest(d),
    };
  }

  /// فيه {count} عروض لك — الصفر مستحيل: الشاشة دي بتفتح على عرض موجود.
  String countQuoteSeveral(int count, int index, AppFormats f) {
    final c = f.digits(count);
    final i = f.digits(index);
    if (!f.isArabic) return count == 1 ? quoteSeveralHintOne(i) : quoteSeveralHint(c, i);
    return switch (arCountFormOf(count)) {
      ArCountForm.zero => quoteSeveralHintFew(c, i),
      ArCountForm.one => quoteSeveralHintOne(i),
      ArCountForm.two => quoteSeveralHintTwo(c, i),
      ArCountForm.few => quoteSeveralHintFew(c, i),
      ArCountForm.many => quoteSeveralHintMany(c, i),
      ArCountForm.rest => quoteSeveralHintRest(c, i),
    };
  }

  /// الطلب فيه {count} وحدات — الصفر والواحد مستحيلين: الشاشة بترسم لما فيه
  /// أكتر من عقد، فالعدد بيوصلها ٢ أو أكتر.
  String countUnits(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? unitsEachHasContractOne : unitsEachHasContract(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => unitsEachHasContractFew(d),
      ArCountForm.one => unitsEachHasContractOne,
      ArCountForm.two => unitsEachHasContractTwo(d),
      ArCountForm.few => unitsEachHasContractFew(d),
      ArCountForm.many => unitsEachHasContractMany(d),
      ArCountForm.rest => unitsEachHasContractRest(d),
    };
  }

  /// من {count} دقايق — الصفر ليه جملته: «من شوية».
  String countMinutesAgo(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? minutesAgoOne : minutesAgo(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => minutesAgoZero,
      ArCountForm.one => minutesAgoOne,
      ArCountForm.two => minutesAgoTwo,
      ArCountForm.few => minutesAgoFew(d),
      ArCountForm.many => minutesAgoMany(d),
      ArCountForm.rest => minutesAgoRest(d),
    };
  }

  /// أوضة واحدة · {count} حقول
  String countOneRoomFields(int n, AppFormats f) {
    final d = f.digits(n);
    if (!f.isArabic) return n == 1 ? oneRoomFieldsOne : oneRoomFields(d);
    return switch (arCountFormOf(n)) {
      ArCountForm.zero => oneRoomFieldsZero,
      ArCountForm.one => oneRoomFieldsOne,
      ArCountForm.two => oneRoomFieldsTwo(d),
      ArCountForm.few => oneRoomFieldsFew(d),
      ArCountForm.many => oneRoomFieldsMany(d),
      ArCountForm.rest => oneRoomFieldsRest(d),
    };
  }

  /// الدفعة الأولى من {count} دفعات · من إجمالي {total} — الصفر مستحيل:
  /// الدفعة الأولى بتتعرض لما فيه دفعات.
  String countFirstOfThree(int count, String totalText, AppFormats f) {
    final c = f.digits(count);
    if (!f.isArabic) return count == 1 ? firstOfThreeOne(totalText) : firstOfThree(c, totalText);
    return switch (arCountFormOf(count)) {
      ArCountForm.zero => firstOfThreeFew(c, totalText),
      ArCountForm.one => firstOfThreeOne(totalText),
      ArCountForm.two => firstOfThreeTwo(c, totalText),
      ArCountForm.few => firstOfThreeFew(c, totalText),
      ArCountForm.many => firstOfThreeMany(c, totalText),
      ArCountForm.rest => firstOfThreeRest(c, totalText),
    };
  }
}
