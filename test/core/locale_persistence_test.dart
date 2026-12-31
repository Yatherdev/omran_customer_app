// ثبات اللغة: اللغة اللي العميل اختارها على الجهاز لازم تفضل بعد إعادة
// التشغيل، ولغة البروفايل تبقى بذرة أول تثبيت بس مش حاكم على الاختيار.
//
// شغّله بـ: flutter test test/core/locale_persistence_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/locale_controller.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/widgets/language_switch.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../harness/support/harness.dart';
import '../support/fonts.dart';

/// بروفايل مزيّف بيسجّل كل كتابة، ويقدر يفشل عمدًا.
class _Profile {
  final List<String> writes = <String>[];
  Object? error;

  Future<void> save(String code) async {
    writes.add(code);
    if (error != null) throw error!;
  }
}

ProviderContainer _boot(_Profile profile) => ProviderContainer(
  overrides: [profileLanguageWriterProvider.overrideWithValue(profile.save)],
);

String _lang(ProviderContainer container) =>
    container.read(localeControllerProvider).languageCode;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  test('اختيار العميل بيفضل بعد إعادة التشغيل والبروفايل مايقلبهوش', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profile = _Profile();

    final first = _boot(profile);
    final firstLocale = first.read(localeControllerProvider.notifier);
    await firstLocale.firstLoad;
    expect(_lang(first), 'ar');

    await firstLocale.setLanguage('en');
    expect(_lang(first), 'en');
    expect(profile.writes, <String>['en']);
    first.dispose();

    // إعادة تشغيل: كونتينر جديد بيقرا نفس المخزن، والبروفايل لسه بيقول ar.
    final second = _boot(profile);
    addTearDown(second.dispose);
    final secondLocale = second.read(localeControllerProvider.notifier);
    await secondLocale.firstLoad;
    expect(_lang(second), 'en', reason: 'الاختيار المحلي هو اللي يحكم');

    await secondLocale.setLocaleFromProfile('ar');
    expect(_lang(second), 'en');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'en');
    expect(profile.writes, <String>[
      'en',
    ], reason: 'البروفايل مايتكتبش تاني من غير اختيار جديد');
  });

  test('أول تثبيت بياخد اللغة من البروفايل ويثبتها على الجهاز', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profile = _Profile();
    final container = _boot(profile);
    addTearDown(container.dispose);
    final locale = container.read(localeControllerProvider.notifier);
    await locale.firstLoad;
    expect(_lang(container), 'ar');

    await locale.setLocaleFromProfile('en');
    expect(_lang(container), 'en');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'en');
    expect(profile.writes, isEmpty, reason: 'البذرة مش اختيار عميل');
  });

  test('فشل كتابة البروفايل مايرجّعش اختيار العميل', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profile = _Profile()..error = Exception('offline');
    final container = _boot(profile);
    addTearDown(container.dispose);
    final locale = container.read(localeControllerProvider.notifier);
    await locale.firstLoad;

    await locale.setLanguage('en');
    expect(_lang(container), 'en');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'en');
    expect(profile.writes, <String>['en']);
  });

  test('اختيار العميل قبل وصول البروفايل مايتكتبش فوقه', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profile = _Profile();
    final container = _boot(profile);
    addTearDown(container.dispose);
    final locale = container.read(localeControllerProvider.notifier);

    // من غير ما نستنى أول قراءة: الاختيار بياخد الأولوية على البذرة.
    await locale.setLanguage('en');
    await locale.setLocaleFromProfile('ar');
    expect(_lang(container), 'en');
  });

  testWidgets('مفتاح اللغة في الواجهة بيحفظ في الجهاز والبروفايل', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final profile = _Profile();
    final container = _boot(profile);
    addTearDown(container.dispose);
    const size = Size(390, 844);
    await tester.binding.setSurfaceSize(size);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeControllerProvider),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: buildAppTheme(sizesFor(size)),
            home: const Scaffold(body: Center(child: OmranLanguageSwitch())),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_lang(container), 'ar');

    await tester.tap(find.byType(OmranLanguageSwitch));
    await tester.pumpAndSettle();

    expect(_lang(container), 'en');
    expect(profile.writes, <String>['en']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'en');
  });
}
