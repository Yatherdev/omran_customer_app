// حالات مراحل الإنتاج على شاشة العميل.
//
// الورشة بتسجل أي مرحلة مش بالترتيب، فممكن «التسليم» يتسجل و«التصنيع» لأ.
// في الحالة دي المرحلة اللي قبل المتسجلة بتتعرض «اتخطّت»، واللي بعدها «لسه ما بدأ».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/order_production_screen.dart';

import '../support/fonts.dart';

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Map<String, dynamic> _data(List<String> recordedKeys) => <String, dynamic>{
      'order_number': 'OM-001164',
      'lead_days': 15,
      'elapsed_days': 1,
      'delivery_date': '2027-01-04',
      'records': [
        for (final k in recordedKeys)
          <String, dynamic>{
            'stage_key': k,
            'happened_on': '2026-12-21',
            'note': 'ملاحظة $k',
            'photos': <Map<String, dynamic>>[],
          },
      ],
    };

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar', null);
  });

  Future<void> pump(WidgetTester tester, Map<String, dynamic> data) async {
    await loadAppFonts();
    const size = Size(390, 844);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(data)),
        realtimeClientProvider.overrideWithValue(null),
      ],
      child: MaterialApp(
        theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1)),
        debugShowCheckedModeBanner: false,
        home: const MediaQuery(
          data: MediaQueryData(size: size),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: OrderProductionScreen(requestId: 'r1'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('التسليم متسجل لوحده: التصنيع والتشطيب «اتخطّت»', (tester) async {
    await pump(tester, _data(['handover']));
    expect(tester.takeException(), isNull);
    expect(find.text('اتخطّت'), findsNWidgets(2));
    expect(find.text('لسه ما بدأ'), findsNothing);
  });

  testWidgets('التصنيع متسجل: الباقي «لسه ما بدأ» ومفيش «اتخطّت»', (tester) async {
    await pump(tester, _data(['manufacturing']));
    expect(find.text('اتخطّت'), findsNothing);
    expect(find.text('لسه ما بدأ'), findsNWidgets(2));
  });

  testWidgets('التصنيع والتسليم متسجلين: التشطيب بس هو اللي «اتخطّت»',
      (tester) async {
    await pump(tester, _data(['manufacturing', 'handover']));
    expect(find.text('اتخطّت'), findsOneWidget);
    expect(find.text('لسه ما بدأ'), findsNothing);
  });

  testWidgets('مفيش سجل خالص: التلاتة «لسه ما بدأ»', (tester) async {
    await pump(tester, _data(const []));
    expect(find.text('اتخطّت'), findsNothing);
    expect(find.text('لسه ما بدأ'), findsNWidgets(3));
  });

  testWidgets('الترتيب ثابت ومفيش وعد بترتيب إجباري تحت الشاشة', (tester) async {
    await pump(tester, _data(['handover']));
    final titles = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .where((d) => d == 'التصنيع' || d == 'التشطيب' || d == 'التسليم')
        .toList();
    expect(titles, ['التصنيع', 'التشطيب', 'التسليم']);
    expect(find.textContaining('قبل ما اللي بعدها تبدأ'), findsNothing);
  });
}
