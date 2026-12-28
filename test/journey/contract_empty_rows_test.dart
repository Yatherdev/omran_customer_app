// عقد لسه متكوّنش: مفيش صفوف فاضية ولا «٠ ج.م»، والرقم يظهر مرة واحدة.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/order_contract_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
  ]) {
    if (!File(s[1]).existsSync()) continue;
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.payload);

  final Map<String, dynamic> payload;

  @override
  Future<Map<String, dynamic>> contract(String requestId, {String? contractId}) async =>
      payload;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// نفس شكل `get_order_contract` لطلب لسه عقده متكوّنش: غلاف بالرقم وباقي
/// الحقول null وpayments فاضية.
Map<String, dynamic> _shell() => <String, dynamic>{
      'order_number': 'OM-001149',
      'customer_name': 'Ahmed Yather',
      'customer_phone': '01507116315',
      'contract': <String, dynamic>{
        'id': null,
        'number': 'OM-001149',
        'issued_at': null,
        'total_egp': null,
        'product_line': null,
        'lead_days': null,
        'delivery_date': null,
        'warranty_months': null,
        'replacement_days': null,
        'terms': null,
        'signed_at': null,
        'payments': <dynamic>[],
      },
    };

Future<void> _pump(WidgetTester tester, Map<String, dynamic> payload) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        realtimeClientProvider.overrideWithValue(null),
        journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(payload)),
      ],
      child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
          const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
        ),
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              builder: (_, __) => const OrderContractScreen(requestId: 'r1'),
            ),
            GoRoute(
              path: '/:rest*',
              builder: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  // الورقة فيها لوجو الشركة: بنحمّله قبل ما ننهي الاختبار عشان مفيش
  // إعادة تخطيط معلّقة بعد ما الشجرة تتقفل.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('عقد لسه بيتجهّز: مفيش صفوف فاضية ولا ٠ ج.م', (tester) async {
    await _loadFonts();
    await _pump(tester, _shell());

    expect(find.text('العقد لسه بيتجهّز'), findsOneWidget);
    // مفيش صفوف التفاصيل أصلاً.
    expect(find.text('المنتج'), findsNothing);
    expect(find.text('الإجمالي'), findsNothing);
    expect(find.text('التسليم المتوقع'), findsNothing);
    expect(find.text('الضمان'), findsNothing);
    expect(find.text('الاستبدال'), findsNothing);
    // مفيش صفر ولا «٠ ج.م» في أي مكان.
    expect(find.textContaining('٠'), findsNothing);
    expect(find.textContaining('ج.م'), findsNothing);
  });

  testWidgets('رقم العقد بيظهر في الترويسة مرة واحدة', (tester) async {
    await _loadFonts();
    final full = _shell();
    (full['contract'] as Map<String, dynamic>)['id'] = 'c1';
    (full['contract'] as Map<String, dynamic>)['total_egp'] = 62000;
    await _pump(tester, full);

    // الورقة زي ورقة العرض: الرقم في الترويسة، والختم، والتذييل — بس الترويسة
    // نفسها مابيتكررش فيها سطر الرقم.
    expect(find.textContaining('رقم العقد'), findsOneWidget);
    expect(find.textContaining('OM-001149'), findsWidgets);
  });
}
