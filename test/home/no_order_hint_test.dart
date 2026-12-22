// كارت الرئيسية لما العميل لسه ما عملش طلب: بيظهر بدل كارت الطلب الحقيقي،
// منظر بس (مش بيتضغط)، والشريط بيمشي دورتين وبعدها يسكت على أول خطوة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fonts.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/presentation/features/home/home_shell.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';
import 'package:omran/widgets/app_card.dart';
import 'package:omran/widgets/app_send_photo_card.dart';

const Size _phone = Size(390, 844);

Widget _host(List<Map<String, dynamic>> requests) => ProviderScope(
      overrides: [
        profileProvider.overrideWith((ref) async => {'full_name': 'أحمد ياسر'}),
        myRequestsProvider.overrideWith((ref) async => requests),
        unreadNotificationsProvider.overrideWith((ref) async => 0),
      ],
      child: MaterialApp(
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

    // الشريط بيمشي لوحده: الخطوة الأولى، وبعدها التانية، وبعدها التالتة.
    expect(find.text('تم الاستلام'), findsOneWidget);

    // ٢.٢ ثانية من أول فريم: الخطوة التانية.
    await tester.pump(const Duration(milliseconds: 2100));
    expect(find.text('عرض السعر'), findsOneWidget);
    expect(find.text('تم الاستلام'), findsNothing);

    // ٤.٤ ثانية: الخطوة التالتة.
    await tester.pump(const Duration(milliseconds: 2200));
    expect(find.text('قيد التنفيذ'), findsOneWidget);

    // بعد دورتين (٩ ثواني): وقف على أول خطوة وخلاص.
    await tester.pump(const Duration(milliseconds: 5000));
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(find.text('قيد التنفيذ'), findsNothing);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('تم الاستلام'), findsOneWidget);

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
