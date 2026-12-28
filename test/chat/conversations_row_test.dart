// صف المحادثة في قايمة المحادثات: اسم الخبير المسؤول بيظهر تحته،
// ومبيظهرش حاجة خالص لو لسه محدش اتعيّن.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/presentation/features/chat/conversations_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _host(OrderThread thread) => ProviderScope(
  child: MaterialApp(
    locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(
      const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
    ),
    debugShowCheckedModeBanner: false,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SingleChildScrollView(child: OrderThreadRow(thread: thread)),
      ),
    ),
  ),
);

void main() {
  testWidgets('اسم الخبير بيظهر تحت عنوان الطلب', (tester) async {
    await tester.pumpWidget(
      _host(
        const OrderThread(
          requestId: 'r1',
          orderNumber: 'OM-001033',
          title: 'مطبخ',
          requestStatus: 'in_production',
          expertName: 'م. كريم',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('الخبير م. كريم'), findsOneWidget);
  });

  testWidgets('مفيش خبير: مفيش سطر زيادة', (tester) async {
    await tester.pumpWidget(
      _host(
        const OrderThread(
          requestId: 'r2',
          orderNumber: 'OM-001034',
          title: 'مطبخ',
          requestStatus: 'submitted',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('الخبير'), findsNothing);
  });
}
