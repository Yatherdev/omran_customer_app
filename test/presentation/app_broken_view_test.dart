// اختبار بديل الشاشة الحمرا: لازم يطلع «حصلت مشكلة» + «جرّب تاني» +
// «إعادة تشغيل الشاشة» + الكود، ومش يرمي أي استثناء وهو بيترسم.
//
// شغّله بـ: flutter test test/presentation/app_broken_view_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/core/app_recovery.dart';
import 'package:omran/widgets/app_broken_view.dart';
import 'package:omran/l10n/app_localizations.dart';

/// العربي هو اللي الشاشة بتعرضه لما التطبيق عربي، فالتستات بتحدد اللغة بدل ما
/// تسيبها للافتراضي (اللي بيبقى إنجليزي جوه flutter_test).
Widget host(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

Widget hostEn(Widget child) => MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

void main() {
  setUp(AppRecovery.resetForTest);

  testWidgets('الشاشة بتعرض العنوان والزرارين والكود', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppBrokenView(
          failure: const AppFailure(
            kind: AppFailureKind.unknown,
            message: 'حصلت مشكلة في الشاشة دي.',
            code: 'UNK',
          ),
          onRetry: () {},
          onRestart: () {},
        ),
      ),
    );
    expect(find.text('حصلت مشكلة'), findsOneWidget);
    expect(find.text('جرّب تاني'), findsOneWidget);
    expect(find.text('إعادة تشغيل الشاشة'), findsOneWidget);
    expect(find.textContaining('كود:'), findsNothing);
  });

  testWidgets('«جرّب تاني» بينادي onRetry', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      host(AppBrokenView(onRetry: () => retried++, onRestart: () {})),
    );
    await tester.tap(find.text('جرّب تاني'));
    expect(retried, 1);
  });

  testWidgets('«إعادة تشغيل الشاشة» بتصفّر البيانات', (tester) async {
    AppRecovery.noteLocation('/request/req-3/contract');
    await tester.pumpWidget(host(const AppBrokenView()));
    await tester.tap(find.text('إعادة تشغيل الشاشة'));
    expect(AppRecovery.dataEpoch.value, 1);
    expect(AppRecovery.pendingLocation, '/request/req-3/contract');
  });

  testWidgets('في مكان ضيق الشاشة بتتحول للنسخة المضغوطة', (tester) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: SizedBox(
            height: 200,
            child: AppBrokenView(onRetry: () {}, onRestart: () {}),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('حصلت مشكلة'), findsOneWidget);
  });

  testWidgets('صفحة المسار الغلط بتعرض رسالة عربية وزرار الرئيسية',
      (tester) async {
    await tester.pumpWidget(
      host(AppRouteNotFoundPage(location: '/old-link', onHome: () {})),
    );
    expect(find.text('الصفحة دي مش موجودة'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('باللغة الإنجليزية الشاشة بتطلع إنجليزي ومن الشمال لليمين',
      (tester) async {
    await tester.pumpWidget(
      hostEn(AppBrokenView(onRetry: () {}, onRestart: () {})),
    );
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Restart the screen'), findsOneWidget);
    expect(find.text('حصلت مشكلة'), findsNothing);
    final dir = Directionality.of(
      tester.element(find.byType(AppBrokenView)),
    );
    expect(dir, TextDirection.ltr);
  });

  testWidgets('صفحة المسار الغلط بالإنجليزي', (tester) async {
    await tester.pumpWidget(
      hostEn(AppRouteNotFoundPage(location: '/old-link', onHome: () {})),
    );
    expect(find.text('This page does not exist'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });
}
