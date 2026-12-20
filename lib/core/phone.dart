// أرقام الموبايل: توحيد الشكل قبل التحقق وقبل الحفظ.
//
// الكيبورد العربي بيكتب ٠١٢٣، واللصق من واتساب بيجيب أرقام عربي-هندية
// ومسافات وشرطات. الرقم اللي بيتحفظ في profiles.phone لازم يبقى لاتيني
// من غير مسافات، عشان الورشة تقدر تتصل وتفتح واتساب، وعشان التحقق
// ما يرفضش رقم صحيح مكتوب بالعربي.
library;

/// بيحوّل الأرقام العربي-هندية (٠-٩) والفارسية (۰-۹) للاتينية،
/// وبيسيب الأرقام اللاتينية زي ما هي، وبيشيل أي حاجة تانية
/// (مسافة، شرطة، قوس، +). النتيجة أرقام بس.
String normalizePhoneDigits(String raw) {
  final out = StringBuffer();
  for (final rune in raw.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      out.writeCharCode(rune - 0x0660 + 0x30);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.writeCharCode(rune - 0x06F0 + 0x30);
    } else if (rune >= 0x30 && rune <= 0x39) {
      out.writeCharCode(rune);
    }
  }
  return out.toString();
}

/// موبايل مصري: ١١ رقم بيبدأ بـ ٠١٠ / ٠١١ / ٠١٢ / ٠١٥.
/// بيتنده على ناتج [normalizePhoneDigits] مش على النص الخام.
bool isValidEgyptianMobile(String normalized) =>
    RegExp(r'^01[0125][0-9]{8}$').hasMatch(normalized);

/// اللي بيتحفظ في الداتابيز: نفس التطبيع، من غير أي رموز.
String phoneForSave(String raw) => normalizePhoneDigits(raw);
