// اختبار تكبير الخط: النظام بيسمح للعميل يكبّر نص التطبيق، والهيدر
// والكروت والشرايط ارتفاعاتها ثابتة. الاختبار بيكبّر النص لأقصى حد
// مسموح في التطبيق (١.٣) ويتأكد إن مفيش سطر بيتقطع ولا شاشة بتطلع
// الشرايط الصفرا.
//
// شغّله بـ: flutter test test/ui/text_scale_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_card.dart';
import 'package:omran/widgets/app_chip.dart';
import 'package:omran/widgets/app_header.dart';
import 'package:omran/l10n/app_localizations.dart';

/// نفس أقصى تكبير مسموح في `OmranCustomerApp`.
const _maxScale = 1.3;

Widget _wrap(Widget child, {double scale = _maxScale}) {
  return ProviderScope(
    child: MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(
      const Sizes(width: 412, height: 844, scale: 1, textScale: 1),
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(412, 844),
        textScaler: TextScaler.linear(scale),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    ),
    ),
  );
}

void main() {
  testWidgets('الهيدر بيسيب عنوان طويل يتقص بدل ما يتكسر', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppHeader(
          title: 'خامات أوضة النوم الرئيسية والانتريه',
          subtitle: 'الخطوة الخامسة من عشرة · الخامات',
          actionLabel: 'تخطي',
          onAction: () {},
          onBack: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('تخطي'), findsOneWidget);
  });

  testWidgets('الكارت والصفوف بتستحمل أقصى تكبير', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Padding(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) => Text(
                    'خامة Good Wood · بيج رملي · طلب عينة',
                    style: AppText.of(context).body,
                  ),
                ),
                const AppDivider(),
                const AppKeyValueRow(label: 'المقاس', value: '٣٢٠ سم'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('شرايط الاختيار بتكبر من غير ما تتقطع', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Padding(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: const <Widget>[
              AppChip(label: 'عندي المقاسات', selected: true),
              AppChip(label: 'عمران يقيس'),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
