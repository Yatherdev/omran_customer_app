import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/delivery_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/data/request_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/journey/order_production_screen.dart';
import 'package:omran/presentation/features/journey/production_data.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

/// الرد الحقيقي لطلب في التصنيع — نفس شكل اللي الرحلة بترجعه.
Map<String, dynamic> _full() => <String, dynamic>{
      'order_number': 'OM-001170',
      'lead_days': 30,
      'elapsed_days': 0,
      'delivery_date': '2027-01-21',
      'engineer_name': 'م. عمر',
      'engineer_hours': 6,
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

/// نفس الطلب بس من غير مهندس ومن غير تواريخ — بيانات ناقصة.
Map<String, dynamic> _partial() => <String, dynamic>{
      'order_number': 'OM-001170',
      'records': <Map<String, dynamic>>[
        <String, dynamic>{'stage_key': 'manufacturing', 'photos': <Map<String, dynamic>>[]},
      ],
    };

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.onStages);
  final Future<Map<String, dynamic>> Function() onStages;
  @override
  Future<Map<String, dynamic>> stages(String requestId) => onStages();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeRequests implements RequestRepository {
  _FakeRequests(this.onFetch);
  final Future<Map<String, dynamic>?> Function() onFetch;
  @override
  Future<Map<String, dynamic>?> fetchRequest(String id) => onFetch();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeDelivery implements DeliveryRepository {
  @override
  Future<Delivery?> fetchDelivery(String requestId) async => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({
  required String lang,
  required Size size,
  required Future<Map<String, dynamic>> Function() stages,
  required Future<Map<String, dynamic>?> Function() request,
}) {
  return ProviderScope(
    overrides: [
      journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(stages)),
      requestRepositoryProvider.overrideWith((ref) => _FakeRequests(request)),
      deliveryRepositoryProvider.overrideWith((ref) => _FakeDelivery()),
      realtimeClientProvider.overrideWithValue(null),
      stagePhotoUrlsProvider.overrideWith((ref, args) async => <String>[]),
      stageImageBuilderProvider
          .overrideWithValue((url) => const SizedBox.shrink()),
    ],
    child: MaterialApp.router(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(sizesFor(size)),
      debugShowCheckedModeBanner: false,
      routerConfig: GoRouter(
        initialLocation: '/order/r1/production',
        routes: [
          GoRoute(
            path: '/order/:id/production',
            builder: (_, state) => OrderProductionScreen(
              requestId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();

  // الخطوط الحقيقية: من غيرها كل حرف بيترسم مربع بعرض حجم الخط، فكل
  // نص طويل بيبان إنه طالع بره الشاشة وده مش صحيح.
  setUpAll(loadAppFonts);

  final states = <String, Future<Map<String, dynamic>> Function()>{
    'full': () async => _full(),
    'partial': () async => _partial(),
    'empty': () async => <String, dynamic>{},
    'loading': () => Completer<Map<String, dynamic>>().future,
    // فشل حقيقي من نوع اللي التطبيق بيرميه، مش Exception عام.
    'error': () async => throw const AppFailure(
          kind: AppFailureKind.offline,
          message: 'مفيش اتصال بالنت. جرّب تاني.',
          messageEn: 'No internet connection. Try again.',
          code: 'offline',
        ),
  };

  for (final entry in states.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = 'production_${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            dataStrings: const <String>['م. عمر', 'قص الخشب وتركيب الهيكل جوه الورشة'],
            app: _app(
              lang: lang,
              size: size,
              stages: entry.value,
              request: () async => <String, dynamic>{
                'id': 'r1',
                'status': 'in_production',
              },
            ),
          );
        });
      }
    }
  }

  tearDownAll(() => report.write('batch3_journey'));
}
