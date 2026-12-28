// حالات مراحل الإنتاج على شاشة العميل.
//
// الورشة بتسجل أي مرحلة مش بالترتيب، فممكن «التسليم» يتسجل و«التصنيع» لأ.
// في الحالة دي المرحلة اللي قبل المتسجلة بتتعرض «اتخطّت»، واللي بعدها «لسه ما بدأ».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/order_production_screen.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.data);
  final Map<String, dynamic> data;
  @override
  Future<Map<String, dynamic>> stages(String requestId) async => data;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeRequests implements RequestRepository {
  _FakeRequests(this.status);
  final String status;
  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      <String, dynamic>{'id': id, 'status': status};
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeDelivery implements DeliveryRepository {
  @override
  Future<Delivery?> fetchDelivery(String requestId) async => const Delivery(
        id: 'd1',
        deliveredAt: '2027-01-14T10:00:00Z',
        rating: null,
        review: null,
        warrantyMonths: 12,
        warrantyStart: '2027-01-14',
        warrantyEnd: '2028-01-14',
      );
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

  Future<void> pump(WidgetTester tester, Map<String, dynamic> data,
      {String status = 'in_production'}) async {
    await loadAppFonts();
    const size = Size(390, 844);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(data)),
        requestRepositoryProvider
            .overrideWith((ref) => _FakeRequests(status)),
        deliveryRepositoryProvider.overrideWith((ref) => _FakeDelivery()),
        realtimeClientProvider.overrideWithValue(null),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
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
    expect(find.text('لم تبدأ بعد'), findsNothing);
  });

  testWidgets('التصنيع متسجل: الباقي «لسه ما بدأ» ومفيش «اتخطّت»', (tester) async {
    await pump(tester, _data(['manufacturing']));
    expect(find.text('اتخطّت'), findsNothing);
    expect(find.text('لم تبدأ بعد'), findsNWidgets(2));
  });

  testWidgets('التصنيع والتسليم متسجلين: التشطيب بس هو اللي «اتخطّت»',
      (tester) async {
    await pump(tester, _data(['manufacturing', 'handover']));
    expect(find.text('اتخطّت'), findsOneWidget);
    expect(find.text('لم تبدأ بعد'), findsNothing);
  });

  testWidgets('مفيش سجل خالص: التلاتة «لسه ما بدأ»', (tester) async {
    await pump(tester, _data(const []));
    expect(find.text('اتخطّت'), findsNothing);
    expect(find.text('لم تبدأ بعد'), findsNWidgets(3));
  });

  testWidgets('الترتيب ثابت ومفيش وعد بترتيب إجباري تحت الشاشة', (tester) async {
    await pump(tester, _data(['handover']));
    final titles = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .where((d) => d == 'التصنيع' || d == 'التشطيب' || d == 'التسليم')
        .toList();
    // عنوان المرحلة الحالية بيتكرر فوق في كارت «شغالين دلوقتي»، فبنتحقق من
    // ترتيب صفوف المراحل نفسها.
    expect(titles.sublist(titles.length - 3), ['التصنيع', 'التشطيب', 'التسليم']);
    expect(find.textContaining('قبل ما اللي بعدها تبدأ'), findsNothing);
  });

  testWidgets('الطلب المتسلّم: «اتسلّم في» بدل شريط المدة', (tester) async {
    await pump(tester, _data(['manufacturing', 'finishing', 'handover']),
        status: 'delivered');
    expect(tester.takeException(), isNull);
    expect(find.textContaining('اتسلّم في'), findsOneWidget);
    expect(find.textContaining('من ١٥'), findsNothing);
    expect(find.byKey(const ValueKey('duration_bar')), findsNothing);
    expect(find.text('مدة التنفيذ'), findsNothing);
  });

  testWidgets('الطلب المقفول: نفس الكارت', (tester) async {
    await pump(tester, _data(['manufacturing', 'finishing', 'handover']),
        status: 'closed');
    expect(find.textContaining('اتسلّم في'), findsOneWidget);
    expect(find.byKey(const ValueKey('duration_bar')), findsNothing);
  });

  testWidgets('الطلب اللي لسه شغال: الشريط زي ما هو', (tester) async {
    await pump(tester, _data(['manufacturing']));
    expect(find.textContaining('من ١٥'), findsOneWidget);
    expect(find.byKey(const ValueKey('duration_bar')), findsOneWidget);
    expect(find.textContaining('اتسلّم في'), findsNothing);
  });
}
