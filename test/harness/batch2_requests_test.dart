import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

Map<String, dynamic> _row({
  String id = 'r1',
  String status = 'in_production',
  String category = 'المطبخ',
  String? orderNumber = 'ORD-2026-0412',
  String createdAt = '2026-12-20T10:00:00Z',
}) =>
    <String, dynamic>{
      'id': id,
      'status': status,
      'draft': false,
      'categories': {'name_ar': category},
      'order_number': orderNumber,
      'created_at': createdAt,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();

  // الخطوط الحقيقية: من غيرها كل حرف بيترسم مربع بعرض حجم الخط، فكل
  // نص طويل بيبان إنه طالع بره الشاشة وده مش صحيح.
  setUpAll(loadAppFonts);

  final states = <String, Future<List<Map<String, dynamic>>> Function()>{
    'empty': () async => <Map<String, dynamic>>[],
    'loading': () => Completer<List<Map<String, dynamic>>>().future,
    'error': () async => throw Exception('network down'),
    'full': () async => <Map<String, dynamic>>[
          _row(),
          _row(id: 'r2', status: 'draft', orderNumber: null),
          _row(id: 'r3', status: 'delivered', category: 'أوضة نوم'),
        ],
    'extreme': () async => <Map<String, dynamic>>[
          _row(
            category: 'المطبخ',
            orderNumber: 'ORD-2026-0000000000412',
            createdAt: '2026-01-01T00:00:00Z',
          ),
        ],
  };

  for (final entry in states.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = 'requests_${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            child: ProviderScope(
              overrides: [
                myRequestsProvider.overrideWith((ref) => entry.value()),
              ],
              child: const RequestsScreen(),
            ),
          );
        });
      }
    }
  }

  tearDownAll(() => report.write('batch2_requests'));
}
