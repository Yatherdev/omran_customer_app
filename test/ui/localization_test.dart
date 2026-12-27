import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _host(Locale locale) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    home: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Directionality(
          textDirection:
              locale.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
          child: Column(
            children: [
              Text(l10n.language),
              Text(l10n.account),
              Text(l10n.save),
            ],
          ),
        );
      },
    ),
  );
}

void main() {
  testWidgets('Arabic localization resolves', (tester) async {
    await tester.pumpWidget(_host(const Locale('ar')));
    await tester.pumpAndSettle();
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('حسابي'), findsOneWidget);
    expect(find.text('حفظ'), findsOneWidget);
  });

  testWidgets('English localization resolves', (tester) async {
    await tester.pumpWidget(_host(const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('My Account'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });
}
