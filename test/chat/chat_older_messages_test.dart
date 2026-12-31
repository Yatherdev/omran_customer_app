// «الرسائل الأقدم»: سطر فوق المحادثة، بيظهر بس لما يبقى فيه رسايل أقدم.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/chat/chat_view.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _wrap(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
        const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    );

List<OmranChatMessage> _messages(int count) => <OmranChatMessage>[
      for (var i = 0; i < count; i++)
        OmranChatMessage(text: 'رسالة $i', mine: false),
    ];

void main() {
  testWidgets('مفيش أقدم: مفيش سطر زيادة', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ChatView(
          messages: _messages(3),
          controller: TextEditingController(),
          onSend: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('الرسائل الأقدم'), findsNothing);
  });

  testWidgets('فيه أقدم: السطر بيظهر وبيطلب الصفحة اللي قبله', (tester) async {
    var asked = 0;
    await tester.pumpWidget(
      _wrap(
        ChatView(
          messages: _messages(3),
          controller: TextEditingController(),
          onSend: () {},
          hasOlder: true,
          onLoadOlder: () => asked++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('الرسائل الأقدم'), findsOneWidget);
    await tester.tap(find.text('الرسائل الأقدم'));
    await tester.pump();
    expect(asked, 1);
  });
}
