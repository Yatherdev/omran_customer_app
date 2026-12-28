// الكراش الحقيقي اللي حصل على جهاز المالك: أعمدة numeric بترجع من السيرفر
// كـ String، فالشاشة كانت بتقع بـ type 'String' is not a subtype of type 'num?'.
// التست ده بيغذي كل حقل رقمي في شاشة «التنفيذ والتسليم» بصيغته النصية
// (وكمان أرقام عربية) ويتأكد إن الشاشة بترندر وتعرض الطلب.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/data/request_repository.dart';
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
  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) async =>
      <String, dynamic>{'id': id, 'status': 'in_production'};
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeDelivery implements DeliveryRepository {
  @override
  Future<Delivery?> fetchDelivery(String requestId) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _NoImages extends HttpOverrides {}

/// كل رقم هنا جاي String زي ما Postgres بيرجّعه، وفيه أرقام عربية كمان.
Map<String, dynamic> _stringNumbers() => <String, dynamic>{
  'order_number': 'OM-001170',
  'lead_days': '30',
  'elapsed_days': '٠',
  'delivery_date': '2027-01-21',
  'engineer_name': 'م. عمر',
  'engineer_hours': '٦',
  'progress_percent': '5',
  'records': <Map<String, dynamic>>[
    <String, dynamic>{
      'stage_key': 'manufacturing',
      'happened_on': '2026-12-22',
      'expected_on': '2027-01-05',
      'note': 'قص الخشب وتركيب الهيكل جوه الورشة',
      'photos': <Map<String, dynamic>>[],
    },
  ],
};

Widget _host(Map<String, dynamic> data) {
  return ProviderScope(
    overrides: [
      journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(data)),
      requestRepositoryProvider.overrideWith((ref) => _FakeRequests()),
      deliveryRepositoryProvider.overrideWith((ref) => _FakeDelivery()),
      realtimeClientProvider.overrideWithValue(null),
    ],
    child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(
        initialLocation: '/order/r1/production',
        routes: [
          GoRoute(
            path: '/order/:id/production',
            builder: (_, state) =>
                OrderProductionScreen(requestId: state.pathParameters['id']!),
          ),
        ],
      ),
      theme: buildAppTheme(
        Sizes(width: 390, height: 844, scale: 1, textScale: 1),
      ),
      debugShowCheckedModeBanner: false,
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await loadAppFonts();
    HttpOverrides.global = _NoImages();
  });

  testWidgets('شاشة التنفيذ بترندر بأرقام نصية من السيرفر', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(_stringNumbers()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // الطلب ظاهر — مش حالة خطأ.
    expect(find.text('OM-001170'), findsWidgets);
    // المدة اتقرأت من النص: عدّاد الأيام دايرة برقم اليوم و«من ٣٠».
    expect(find.byKey(const ValueKey('duration_bar')), findsOneWidget);
    expect(find.text('١'), findsWidgets);
    expect(find.text('من ٣٠'), findsOneWidget);
    expect(find.text('فاضل'), findsOneWidget);
    expect(find.text('٢٩ يوم'), findsOneWidget);
    // المرحلة الحالية: عنوانها ظاهر في بلوكها وفي القايمة.
    expect(find.text('التصنيع'), findsWidgets);
  });

  testWidgets('حقل رقمي بايظ مايوقّعش الشاشة', (tester) async {
    final data = _stringNumbers()
      ..['lead_days'] = 'غير رقم'
      ..['elapsed_days'] = null
      ..['engineer_hours'] = <String, dynamic>{};
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(data));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('OM-001170'), findsWidgets);
    expect(find.textContaining('التصنيع'), findsWidgets);
  });
}
