import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omran/core/locale_controller.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/auth/signup_screen.dart';
import 'package:omran/presentation/features/delivery/delivery_rating_moment.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

class _FakeDelivery implements DeliveryRepository {
  int submitCalls = 0;
  int? lastRating;

  @override
  Future<void> submitDelivery({
    required String requestId,
    int? rating,
    String? review,
  }) async {
    submitCalls++;
    lastRating = rating;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _pending = PendingDeliveryRating(
  deliveryId: 'd1',
  requestId: 'r1',
  orderNumber: 'OM-001170',
  deliveredAtIso: '2026-12-28T10:00:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  /// التبديل وسط الشغل: اللي كتبه العميل لازم يفضل مكانه، والواجهة تتقلب.
  for (final from in <String>['ar', 'en']) {
    testWidgets('language switch keeps what was typed ($from)', (tester) async {
      SharedPreferences.setMockInitialValues({'app_locale': from});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: Consumer(builder: (c, ref, _) => MaterialApp(
              locale: ref.watch(localeControllerProvider),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: buildAppTheme(sizesFor(const Size(390, 844))),
              home: ProviderScope(
                overrides: [
                  authFlagsProvider
                      .overrideWith((ref) async => AuthFlags.fallback),
                ],
                child: const SignupScreen(),
              ),
            )),
      ));
      await tester.pump(const Duration(milliseconds: 300));

      final fields = find.byType(TextField);
      expect(fields, findsWidgets);
      await tester.enterText(fields.at(0), 'Yasmin Adel');
      await tester.enterText(fields.at(1), '01012345678');
      await tester.pump();

      final before = tester.widget<TextField>(fields.at(0)).controller?.text;
      expect(before, 'Yasmin Adel');

      // التبديل للغة التانية وسط الفورم.
      final other = from == 'ar' ? 'en' : 'ar';
      await container.read(localeControllerProvider.notifier).setLanguage(other);
      await tester.pump(const Duration(milliseconds: 400));
      // لو التبديل بيرجع لحاله بعد شوية، دي مسألة توقيت مش ترجمة ناقصة.
      await tester.pump(const Duration(seconds: 1));
      final langAfter = container.read(localeControllerProvider).languageCode;
      report.add('switch_to_$other', 'locale_after', langAfter);

      final after = tester.widget<TextField>(fields.at(0)).controller?.text;
      expect(after, 'Yasmin Adel',
          reason: 'the typed name must survive the language switch');
      expect(tester.widget<TextField>(fields.at(1)).controller?.text,
          '01012345678');

      // والقايمة اللي على الشاشة بقت بلغة الواجهة الجديدة.
      final texts = <String>[
        for (final e in find.byType(Text).evaluate())
          if ((e.widget as Text).data != null) (e.widget as Text).data!,
      ];
      final arabic = RegExp(r'[\u0600-\u06FF]');
      if (other == 'en') {
        final leaked = texts
            .where((t) => t.isNotEmpty && arabic.hasMatch(t) && !t.contains('Yasmin'))
            .toList();
        if (leaked.isNotEmpty) {
          report.add('switch_to_en', 'untranslated', leaked.join(' | '));
        }
      }
    });
  }

  testWidgets('dismissing the rating dialog does not record a rating',
      (tester) async {
    final repo = _FakeDelivery();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(ProviderScope(
      overrides: [deliveryRepositoryProvider.overrideWith((ref) => repo)],
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDeliveryRatingMoment(c, pending: _pending),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(DeliveryRatingMoment), findsOneWidget);

    // إغلاق بالضغط بره الدايلوج: مفيش تقييم بيتسجل.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(DeliveryRatingMoment), findsNothing);
    expect(repo.submitCalls, 0,
        reason: 'dismissing must not record a rating');
  });

  testWidgets('choosing stars and saving records exactly one rating',
      (tester) async {
    final repo = _FakeDelivery();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(ProviderScope(
      overrides: [deliveryRepositoryProvider.overrideWith((ref) => repo)],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDeliveryRatingMoment(c, pending: _pending),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final stars = find.byIcon(Icons.star_outline_rounded);
    expect(stars, findsWidgets);
    await tester.tap(stars.at(4));
    await tester.pumpAndSettle();

    // زرار الإرسال (مش «بعدين»).
    final l10n = AppLocalizations.of(tester.element(find.byType(DeliveryRatingMoment)));
    await tester.tap(find.text(l10n.ratingSubmit));
    await tester.pumpAndSettle();
    report.add('rating', 'recorded',
        'calls ${repo.submitCalls}, rating ${repo.lastRating}');
    expect(repo.submitCalls, 1);
    expect(repo.lastRating, 5);
  });

  tearDownAll(() => report.write('batch8_flows'));
}
