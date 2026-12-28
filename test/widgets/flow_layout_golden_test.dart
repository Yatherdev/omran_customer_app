// صور مرجعية لتخطيط شاشات الفلو: الهيدر وشريط الخطوات والبادي والفوتر.
// بتتأكد إن الشكل ما اتغيرش لما الكود الداخلي بيتظبط.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/new_request/order_steps.dart';
import 'package:omran/widgets/app_button.dart';
import 'package:omran/widgets/app_flow_body.dart';
import 'package:omran/widgets/app_flow_scaffold.dart';
import 'package:omran/l10n/app_localizations.dart';

const _steps = OrderSteps(<String>['الصور', 'المقاسات', 'المراجعة']);

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
          const Sizes(width: 412, height: 915, scale: 1, textScale: 1)),
      debugShowCheckedModeBanner: false,
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

Widget _content() => const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('محتوى الشاشة'),
        SizedBox(height: 12),
        Text('سطر تاني من المحتوى'),
      ],
    );

Widget _banner() => const Material(
      color: Color(0xFFFFF7E8),
      child: Padding(
        padding: EdgeInsets.all(8),
        child: Text('مفيش اتصال بالإنترنت'),
      ),
    );

void main() {
  testWidgets('flow scaffold', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_host(AppFlowScaffold(
      title: 'مطبخ · تفاصيل',
      steps: _steps,
      step: 2,
      banner: _banner(),
      busy: true,
      body: _content(),
      primary: AppButton(label: 'التالي: المراجعة', onPressed: () {}),
      secondary: AppButtonSecondary(label: 'رجوع', onPressed: () {}),
      onBack: () {},
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(AppFlowScaffold),
        matchesGoldenFile('../goldens/flow_scaffold.png'));
  });

  testWidgets('flow body', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 500));
    await tester.pumpWidget(_host(SizedBox(
      height: 500,
      child: AppFlowBody(
        banner: _banner(),
        busy: true,
        body: _content(),
        primary: AppButton(label: 'التالي: المراجعة', onPressed: () {}),
        secondary: AppButtonSecondary(label: 'رجوع', onPressed: () {}),
      ),
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(AppFlowBody),
        matchesGoldenFile('../goldens/flow_body.png'));
  });
}
