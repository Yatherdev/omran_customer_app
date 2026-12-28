/// القيم العربي اللي بتتبعت للورشة زي ما هي، واللي بيتعرض للعميل بلغته.
///
/// العربي هو المفتاح: نفس النص اللي بيتبعت في طلب التعديل، فمفيش قيمة
/// بتتبدل بنص إنجليزي في الطريق للداتابيز. الإنجليزي للعرض بس.
library;

/// أسباب طلب التعديل.
const Map<String, String> kQuoteReasonEn = <String, String>{
  'السعر أعلى من ميزانيتي': 'The price is above my budget',
  'الخامة أو اللون': 'The material or the colour',
  'المقاسات': 'The measurements',
  'مدة التنفيذ': 'The lead time',
  'حاجة تانية': 'Something else',
};

/// السبب زي ما بيتعرض: العربي زي ما هو، والإنجليزي من الخريطة.
String localizedQuoteReason(String arabic, {required bool isArabic}) =>
    isArabic ? arabic : (kQuoteReasonEn[arabic] ?? arabic);
