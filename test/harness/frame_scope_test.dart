// الإطار المشترك (الهيدر + الجسم + الفوتر) لازم يفضل زي ما هو لكل الشاشات
// اللي برّه الرحلة. العمود المتوسّط في التابلت بيتفعّل بس لما الشاشة تطلبه.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/new_request/order_steps.dart';
import 'package:omran/widgets/app_flow_scaffold.dart';

Widget _host(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(
        const Sizes(width: 1024, height: 1366, scale: 1, textScale: 1),
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    );

void main() {
  testWidgets('شاشة برّه الرحلة: المحتوى بعرض الشاشة زي الأصل', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 1366));
    await tester.pumpWidget(_host(
      AppFlowScaffold(
        title: 'شاشة تانية',
        steps: const OrderSteps(<String>['واحد']),
        step: 1,
        showProgress: false,
        body: Container(
          key: const Key('outside'),
          color: const Color(0xFF000000),
          height: 100,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // ١٠٢٤ ناقص هامش الشاشة (١٦ من كل ناحية).
    expect(tester.getSize(find.byKey(const Key('outside'))).width, 992);
  });

  testWidgets('شاشة الرحلة: العمود ٧٢٠ في النص', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 1366));
    await tester.pumpWidget(_host(
      AppFlowScaffold(
        title: 'خطوة',
        steps: const OrderSteps(<String>['واحد']),
        step: 1,
        contentMaxWidth: 720,
        showProgress: false,
        body: Container(
          key: const Key('inside'),
          color: const Color(0xFF000000),
          height: 100,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('inside'))).width, 688);
  });
}
