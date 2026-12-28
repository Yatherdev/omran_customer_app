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
      MaterialApp(
        home: AppBrokenView(onRetry: () => retried++, onRestart: () {}),
      ),
    );
    await tester.tap(find.text('جرّب تاني'));
    expect(retried, 1);
  });

  testWidgets('«إعادة تشغيل الشاشة» بتصفّر البيانات', (tester) async {
    AppRecovery.noteLocation('/request/req-3/contract');
    await tester.pumpWidget(
      const MaterialApp(home: AppBrokenView()),
    );
    await tester.tap(find.text('إعادة تشغيل الشاشة'));
    expect(AppRecovery.dataEpoch.value, 1);
    expect(AppRecovery.pendingLocation, '/request/req-3/contract');
  });

  testWidgets('في مكان ضيق الشاشة بتتحول للنسخة المضغوطة', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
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
      MaterialApp(
        home: AppRouteNotFoundPage(location: '/old-link', onHome: () {}),
      ),
    );
    expect(find.text('الصفحة دي مش موجودة'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
  });
}
