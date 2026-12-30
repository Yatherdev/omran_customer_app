import 'package:shared_preferences/shared_preferences.dart';

/// «الجديد في النسخة»: المحتوى في مكان واحد، والعرض مرة واحدة لكل نسخة.
///
/// المحتوى هنا مش في الودجت: كل نسخة ليها مدخلها، والنص بلغتين جنب بعض زي
/// الوثائق القانونية. إضافة نسخة جديدة = مدخل جديد في [kWhatsNewReleases]،
/// من غير ما الودجت تتلمس.

/// سطر واحد في الدايلوج، بالعربي والإنجليزي.
class WhatsNewPoint {
  const WhatsNewPoint({required this.ar, required this.en});

  final String ar;
  final String en;

  String text(String languageCode) => languageCode == 'en' ? en : ar;
}

/// اللي اتغير في نسخة واحدة.
class WhatsNewRelease {
  const WhatsNewRelease({
    required this.version,
    required this.titleAr,
    required this.titleEn,
    required this.ctaAr,
    required this.ctaEn,
    required this.points,
  });

  /// نفس رقم النسخة اللي بييجي من PackageInfo (زي 1.0.0).
  final String version;
  final String titleAr;
  final String titleEn;
  final String ctaAr;
  final String ctaEn;
  final List<WhatsNewPoint> points;

  String title(String languageCode) => languageCode == 'en' ? titleEn : titleAr;

  String cta(String languageCode) => languageCode == 'en' ? ctaEn : ctaAr;
}

/// محتوى النسخ. الأحدث فوق.
const Map<String, WhatsNewRelease> kWhatsNewReleases = <String, WhatsNewRelease>{
  '1.0.0': WhatsNewRelease(
    version: '1.0.0',
    titleAr: 'الجديد في النسخة دي',
    titleEn: 'What is new in this version',
    ctaAr: 'تمام',
    ctaEn: 'Got it',
    points: <WhatsNewPoint>[
      WhatsNewPoint(
        ar: 'التطبيق كله بقى إنجليزي، مش الأزرار بس.',
        en: 'The whole app speaks English, not just the buttons.',
      ),
      WhatsNewPoint(
        ar: 'العربي زي ما هو في الإعدادات.',
        en: 'Arabic is still in the settings.',
      ),
      WhatsNewPoint(
        ar: 'العقد والشروط وسياسة الخصوصية بقوا بلغة العميل.',
        en: "The contract, the terms and the privacy policy are in the customer's language.",
      ),
      WhatsNewPoint(
        ar: 'اسم الشركة وعنوانها في العقد بقوا إنجليزي.',
        en: 'The company name and address in the contract are in English.',
      ),
      WhatsNewPoint(
        ar: 'لو التحميل فشل، شاشة الخطأ بتظهر بدل ما التطبيق يقفل.',
        en: 'A failed load shows the error screen instead of closing the app.',
      ),
      WhatsNewPoint(
        ar: 'الأزرار الصغيرة كبّرناها عشان تتضغط بسهولة.',
        en: 'Small buttons are bigger now, so they are easy to tap.',
      ),
    ],
  ),
};

/// مدخل النسخة الحالية، أو null لو النسخة دي ملهاش محتوى.
WhatsNewRelease? whatsNewFor(String version) => kWhatsNewReleases[version];

/// مفتاح التخزين المحلي: آخر نسخة اتعرّض للعميل إنها جديدة عليه.
const String kWhatsNewSeenKey = 'whats_new_seen_version';

/// «اتعرضت قبل كده؟»: محلي، ومرتبط برقم النسخة.
///
/// لو المفتاح مش موجود أو القراية فشلت، بنعرض الدايلوج بدل ما نبلعه: العميل
/// يشوف اللي اتغير أهم من إننا نتجنب تكرار في حالة نادرة.
class WhatsNewStore {
  const WhatsNewStore();

  Future<String?> seenVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(kWhatsNewSeenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> markSeen(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kWhatsNewSeenKey, version);
    } catch (_) {
      // الكتابة فشلت: أسوأ حالة إن الدايلوج يظهر تاني، وده مقبول.
    }
  }

  /// بيتنادى قبل العرض، زي دايلوج تقييم التسليم: لو التطبيق قفل في نص
  /// الدايلوج، مايتسألش تاني على نفس النسخة.
  Future<bool> shouldShow(String version) async {
    if (whatsNewFor(version) == null) return false;
    final seen = await seenVersion();
    return seen != version;
  }
}
