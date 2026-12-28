// «كلمنا من غير طلب»: الكارت اللي بيفتح محادثة عامة من غير طلب.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/presentation/features/chat/conversations_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

class _FakeChat implements ChatRepository {
  int generalCalls = 0;

  @override
  Future<String> openGeneralChat() async {
    generalCalls += 1;
    return 'c-general';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('كارت «كلمنا من غير طلب» بيفتح محادثة عامة', (tester) async {
    final fake = _FakeChat();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [chatRepositoryProvider.overrideWithValue(fake)],
        child: MaterialApp(
          locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
          ),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: GeneralChatCard(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('كلمنا من غير طلب'), findsOneWidget);
    expect(find.text('سؤال عن الأسعار أو الخامات'), findsOneWidget);

    await tester.tap(find.text('كلمنا من غير طلب'));
    await tester.pumpAndSettle();
    expect(fake.generalCalls, 1);
  });
}
