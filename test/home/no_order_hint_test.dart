// كارت الرئيسية لما العميل لسه ما عملش طلب: بيظهر بدل كارت الطلب الحقيقي،
// منظر بس (مش بيتضغط)، والشريط بيمشي دورتين وبعدها يسكت على أول خطوة.
//
// الوسم والشريط بيتحركوا بنفس القيمة: الخطوة اللي دايرهها ذهبية في الشريط
// هي نفسها اللي الوسم بيسمّيها، في أي فريم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fonts.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/presentation/features/home/home_shell.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';
import 'package:omran/widgets/app_card.dart';
import 'package:omran/widgets/app_send_photo_card.dart';
import 'package:omran/l10n/app_localizations.dart';

const Size _phone = Size(390, 844);

Widget _host(List<Map<String, dynamic>> requests) => ProviderScope(
      overrides: [
        profileProvider.overrideWith((ref) async => {'full_name': 'أحمد ياسر'}),
        myRequestsProvider.overrideWith((ref) async => requests),
        unreadNotificationsProvider.overrideWith((ref) async => 0),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(size: _phone),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: HomeScreen()),
          ),
        ),
      ),
    );

final Map<String, dynamic> _liveOrder = <String, dynamic>{
  'id': 'r1',
  'status': 'in_production',
  'draft': false,
  'categories': {'name_ar': 'مطبخ'},
};

/// رقم الخطوة اللي دايرهها ذهبية في شريط الكارت — يعني الخطوة الشغالة
/// زي ما الشريط نفسه بيرسمها.
String? _activeStepDigit(WidgetTester tester) {
  for (final Element e in find.byType(Container).evaluate()) {
    final Container c = e.widget as Container;
    final Decoration? d = c.decoration;
    if (d is! BoxDecoration || d.shape != BoxShape.circle) continue;
    if (d.color != AppColors.accentGold) continue;
    final Finder text =
        find.descendant(of: find.byWidget(c), matching: find.byType(Text));
    if (text.evaluate().isEmpty) continue;
    return (text.evaluate().first.widget as Text).data;
  }
  return null;
}

/// بيقفل الشجرة ويصرف التايمرات اللي فاضلة (زرار «ابدأ طلب جديد» بيلف
/// ٤ دورات في أول ١٨ ثانية)، عشان التست ما يفشلش بتايمر معلّق.
Future<void> _flush(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 25));
}

AppCard _cardWith(WidgetTester tester, String text) => tester.widget<AppCard>(
      find
          .ancestor(
            of: find.text(text),
            matching: find.byType(AppCard),
          )
          .first,
    );

void main() {
  setUpAll(loadAppFonts);

  testWidgets('من غير طلب: كارت الهينت بدل كارت الطلب، ومش بيتضغط',
      (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    await tester.pumpWidget(_host(const []));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);

    // كارت الهينت: عنوانه «كده هتتابع طلبك»، ومفيش كارت «ابعت صورة».
    expect(find.text('كده هتتابع طلبك'), findsOneWidget);
    expect(find.text('طلبك الحالي'), findsOneWidget);
    expect(find.byType(AppSendPhotoCard), findsNothing);

    // منظر بس: الكارت اللي جواه الهينت مفيهوش onTap.
    expect(_cardWith(tester, 'كده هتتابع طلبك').onTap, isNull);

    // أول خطوة: الوسم «تم الاستلام» والشريط واقف على الخطوة الأولى.
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(_activeStepDigit(tester), arDigits(1));

    // الخطوة التانية: الوسم «عرض السعر» والشريط على التانية.
    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.text('عرض السعر'), findsOneWidget);
    expect(find.text('قيد التنفيذ'), findsNothing);
    expect(_activeStepDigit(tester), arDigits(2));

    // الخطوة التالتة: الوسم «قيد التنفيذ» والشريط على التالتة.
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('قيد التنفيذ'), findsOneWidget);
    expect(find.text('عرض السعر'), findsNothing);
    expect(_activeStepDigit(tester), arDigits(3));

    // الدورة التانية بتبدأ من الأول.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(_activeStepDigit(tester), arDigits(1));

    // ونفس الرحلة تاني، وبعدها وقف على أول خطوة وخلاص.
    await tester.pump(const Duration(milliseconds: 4400));
    expect(find.text('قيد التنفيذ'), findsOneWidget);
    expect(_activeStepDigit(tester), arDigits(3));

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(_activeStepDigit(tester), arDigits(1));

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(_activeStepDigit(tester), arDigits(1));

    await _flush(tester);
  });

  testWidgets('مع طلب حقيقي: كارت الطلب بيظهر والهينت بيتشال', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    await tester.pumpWidget(_host([_liveOrder]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);

    expect(find.text('كده هتتابع طلبك'), findsNothing);
    expect(find.text('مطبخ'), findsOneWidget);
    expect(find.text('في التصنيع'), findsOneWidget);

    // كارت الطلب الحقيقي بيتضغط ويفتح الطلب.
    expect(_cardWith(tester, 'طلبك الحالي').onTap, isNotNull);

    await _flush(tester);
  });
}
