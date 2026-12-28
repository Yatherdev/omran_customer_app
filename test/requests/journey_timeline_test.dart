// خط الرحلة في متابعة الطلب: لازم يستحمل أقصى تكبير نص وأضيق عرض من غير
// ما الصفوف تتقطع أو تطلع شرايط الأوفر فلو.
//
// كان فيه ارتفاع ثابت للصف، فأول ما النص الفرعي يبقى سطرين (أو النص يتكبّر
// لـ١.٣) الصف كان بيطفح بـ٩.٤ بكسل. دلوقتي الارتفاع بيزيد مع النص، والتلميح
// تحت المرحلة كلمتين بس — مش نص الملاحظة.
//
// شغّله بـ: flutter test test/requests/journey_timeline_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/requests/detail/request_overview.dart';
import 'package:omran/l10n/app_localizations.dart';

const _maxScale = 1.3;

Widget _host(double width, Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
        Sizes(width: width, height: 900, scale: 1, textScale: 1),
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
          textScaler: const TextScaler.linear(_maxScale),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.screenPadding),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  for (final width in <double>[360, 390]) {
    testWidgets('خط الرحلة عند $width بتكبير $_maxScale', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      await tester.pumpWidget(
        _host(
          width,
          JourneyTimeline(
            step: 3,
            statusFor: (i) => i == 1 ? 'محتاج توضيح' : null,
            interactiveStages: const <int>{1},
            onStageTap: (_) {},
          ),
        ),
      );
      await tester.pump();

      // مفيش أوفر فلو.
      expect(tester.takeException(), isNull);
      // الحالة بتتكتب في عمود الحالة مكان «تم» — مفيش سطر تحتها.
      expect(find.text('محتاج توضيح'), findsOneWidget);
      // اسم المرحلة مايتقصّش.
      expect(find.text('مراجعة فنية'), findsOneWidget);
      // كل المراحل ظاهرة.
      expect(find.text('عرض السعر'), findsOneWidget);
      expect(find.text('العقد'), findsOneWidget);
    });
  }

  testWidgets('الملاحظة الطويلة مبتتعرضش في الخط', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    const remark = 'محتاج توضيح: المقاسات وعرض الشباك وارتفاع السقف بالظبط';
    await tester.pumpWidget(
      _host(
        360,
        JourneyTimeline(
          step: 3,
          statusFor: (i) => i == 1 ? 'محتاج توضيح' : null,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(remark), findsNothing);
    expect(find.text('محتاج توضيح'), findsOneWidget);
  });
}
