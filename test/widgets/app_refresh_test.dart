// السحب لتحديث: مفيش مؤشر دايرة خالص، والشريط الرفيع بيفضل شغال طول الجلب.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/widgets/app_refresh.dart';
import 'package:omran/l10n/app_localizations.dart';

void main() {
  testWidgets('السحب لتحديث: مفيش دايرة، والشريط بيفضل طول الجلب',
      (tester) async {
    final gate = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: AppRefresh(
          onRefresh: () => gate.future,
          child: ListView(children: const <Widget>[SizedBox(height: 1200)]),
        ),
      ),
    ));
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // الشريط ظهر، ومفيش أي مؤشر دايرة (ولا ظلّه).
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsNothing);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('refreshAll بيستنى القراية الجديدة مش بيرجع على طول',
      (tester) async {
    final gate = Completer<void>();
    var calls = 0;
    final provider = FutureProvider<int>((ref) async {
      calls++;
      if (calls > 1) await gate.future;
      return calls;
    });
    var done = false;

    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Consumer(builder: (context, ref, _) {
          ref.watch(provider);
          return TextButton(
            onPressed: () async {
              await refreshAll(ref, <ProviderOrFamily>[provider]);
              done = true;
            },
            child: const Text('r'),
          );
        }),
      ),
    ));
    await tester.pump();

    await tester.tap(find.text('r'));
    await tester.pump();
    await tester.pump();
    expect(done, isFalse, reason: 'لسه بيستنى الجلب');

    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(done, isTrue);
  });
}
