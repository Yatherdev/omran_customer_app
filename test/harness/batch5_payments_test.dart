import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/payment/payment_data.dart';
import 'package:omran/presentation/features/payment/payment_due_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

OrderPaymentRow _pay({
  required String id,
  required String kind,
  required double amount,
  required String state,
  bool dueNow = false,
  int? percent = 30,
  String? rejectReason,
}) =>
    OrderPaymentRow(
      id: id,
      kind: kind,
      amountEgp: amount,
      percent: percent,
      state: state,
      rejectReason: rejectReason,
      dueNow: dueNow,
      dueAt: null,
      paidAt: null,
    );

Widget _app({
  required String lang,
  required Size size,
  required Future<List<OrderPaymentRow>> Function() rows,
}) =>
    ProviderScope(
      overrides: [orderPaymentsProvider('req-1').overrideWith((ref) => rows())],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(size)),
        debugShowCheckedModeBanner: false,
        home: const PaymentDueScreen(requestId: 'req-1'),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  final states = <String, Future<List<OrderPaymentRow>> Function()>{
    'three': () async => <OrderPaymentRow>[
          _pay(id: 'p1', kind: 'deposit', amount: 19280, state: 'paid', percent: 40),
          _pay(id: 'p2', kind: 'making', amount: 14460, state: 'due', dueNow: true),
          _pay(id: 'p3', kind: 'delivery', amount: 14460, state: 'due'),
        ],
    'rejected': () async => <OrderPaymentRow>[
          _pay(
            id: 'p2',
            kind: 'making',
            amount: 14460,
            state: 'rejected',
            dueNow: true,
            rejectReason: 'الصورة مش واضحة',
          ),
        ],
    'empty': () async => <OrderPaymentRow>[],
    'loading': () => Completer<List<OrderPaymentRow>>().future,
    'error': () async => throw const AppFailure(
          kind: AppFailureKind.offline,
          message: 'مفيش اتصال',
          messageEn: 'No connection',
          code: 'offline',
        ),
  };

  for (final entry in states.entries) {
    for (final lang in <String>['ar', 'en']) {
      for (final size in <Size>[const Size(390, 844), const Size(320, 640)]) {
        final name = 'payment_${entry.key}_${lang}_${size.width.toInt()}';
        testWidgets(name, (tester) async {
          await runAppCase(
            tester,
            report,
            name: name,
            lang: lang,
            size: size,
            // سبب الرفض نص حرّ كتبه الموظف.
            dataStrings: const <String>['الصورة مش واضحة'],
            app: _app(lang: lang, size: size, rows: entry.value),
          );
        });
      }
    }
  }

  tearDownAll(() => report.write('batch5_payments'));
}
