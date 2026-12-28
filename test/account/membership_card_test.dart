import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/presentation/features/account/account_scaffold.dart';
import 'package:omran/presentation/features/account/membership_card.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _wrap(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
      ),
    );

void main() {
  test('الموبايل بأرقام عربي ومجموعات', () {
    expect(formatPhoneLatin('01023456789'), ltrIsolate('010 2345 6789'));
    expect(formatPhoneLatin('010 2345 6789'), ltrIsolate('010 2345 6789'));
    expect(formatPhoneLatin(''), '');
  });

  testWidgets('كارت العضوية: الاسم والموبايل وسطر العضوية واللوجو', (tester) async {
    await tester.pumpWidget(_wrap(
      const MembershipCard(name: 'أحمد ياسر', phone: '01023456789'),
    ));
    await tester.pump();
    expect(find.text('أحمد ياسر'), findsOneWidget);
    expect(find.textContaining('010 2345 6789'), findsOneWidget);
    expect(find.text('عضوية عمران'), findsOneWidget);
    // قلم التعديل جوه الكارت، على ناحية اللوجو.
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('من غير رقم الكارت بيفضل شغال', (tester) async {
    await tester.pumpWidget(_wrap(
      const MembershipCard(name: 'أحمد ياسر', phone: ''),
    ));
    await tester.pump();
    expect(find.text('أحمد ياسر'), findsOneWidget);
  });

  testWidgets('صف حسابي بيوري القيمة جنبه', (tester) async {
    await tester.pumpWidget(_wrap(
      const AccountRow(
        icon: Icons.location_on_outlined,
        label: 'العناوين',
        value: 'عنوانين',
      ),
    ));
    expect(find.text('العناوين'), findsOneWidget);
    expect(find.text('عنوانين'), findsOneWidget);
    // في RTL الشيفرون بيتقلب: chevron_right هو اللي بيطلع شكله «<» ناحية
    // الشمال، يعني في اتجاه التقدّم. chevron_left بيطلع «>» وبيبص لورا.
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });
}
