import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/legal/legal_localized.dart';
import 'package:omran/core/workshop_info.dart';
import 'package:omran/presentation/features/account/about_view.dart';
import 'package:omran/presentation/features/account/legal_view.dart';
import 'package:omran/presentation/features/account/privacy_view.dart';
import 'package:omran/presentation/features/account/terms_view.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();

  // الخطوط الحقيقية: من غيرها كل حرف بيترسم مربع بعرض حجم الخط، فكل
  // نص طويل بيبان إنه طالع بره الشاشة وده مش صحيح.
  setUpAll(loadAppFonts);

  final screens = <String, Widget Function(String)>{
    'about': (lang) => AboutOmranView(
          address: lang == 'en' ? WorkshopInfo.addressEn : WorkshopInfo.address,
          phones: '${WorkshopInfo.phone1Dial} / ${WorkshopInfo.phone2Dial}',
          hours: lang == 'en' ? WorkshopInfo.hoursEn : WorkshopInfo.hours,
          version: '1.0.0',
          onPrivacy: () {},
          onTerms: () {},
          onReplacement: () {},
        ),
    'privacy': (lang) => const PrivacyView(),
    'terms': (lang) => const TermsView(),
    'warranty': (lang) => OmranLegalView(doc: replacementWarrantyDocFor(lang)),
  };

  final combos = <List<Object>>[
    [const Size(320, 640), 2.0],
    [const Size(390, 844), 1.0],
    [const Size(1024, 1366), 1.0],
  ];

  for (final entry in screens.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final combo in combos) {
        final size = combo[0] as Size;
        final scale = combo[1] as double;
        final name =
            '${entry.key}_${lang}_${size.width.toInt()}_x$scale';
        testWidgets(name, (tester) async {
          await runCase(tester, report,
              name: name,
              child: entry.value(lang),
              lang: lang,
              size: size,
              textScale: scale);
        });
      }
    }
  }

  tearDownAll(() => report.write('batch1_static'));
}
