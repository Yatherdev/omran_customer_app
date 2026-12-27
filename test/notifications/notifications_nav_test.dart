// الضغط على الإشعار بيفتح الوجهة الصح: رد المحادثة بيفتح المحادثة نفسها،
// والإشعار القديم اللي مفيهوش conversation_id بيدوّر عليها من الطلب.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';

class _FakeChat implements ChatApi {
  _FakeChat({this.conversationId = 'conv-from-request'});

  final String? conversationId;
  final List<String> askedFor = <String>[];

  @override
  Future<String> openRequestChat(String requestId) async {
    askedFor.add(requestId);
    if (conversationId == null) throw StateError('no conversation');
    return conversationId!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Map<String, dynamic> _row(String type, {String? conv, String? req}) => {
  'id': 'n-$type-$conv',
  'type': type,
  'payload': {
    'title_ar': 'عنوان',
    'body_ar': 'نص',
    if (req != null) 'request_id': req,
    if (conv != null) 'conversation_id': conv,
  },
  'read_at': null,
  'created_at': '2026-12-21T08:00:00Z',
};

Future<GoRouter> _pump(
  WidgetTester tester,
  List<Map<String, dynamic>> rows,
  _FakeChat chat,
) async {
  final router = GoRouter(
    initialLocation: '/notifications',
    routes: [
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, s) => Text('CHAT ${s.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/request/:id',
        builder: (_, s) => Text('REQUEST ${s.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/request/:id/payments',
        builder: (_, s) => Text('PAYMENTS ${s.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/request/:id/quote-ready',
        builder: (_, s) => Text('QUOTE ${s.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/request/:id/delivery',
        builder: (_, s) => Text('DELIVERY ${s.pathParameters['id']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        myNotificationsProvider.overrideWith((ref) async => rows),
        chatRepositoryProvider.overrideWithValue(chat),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('رد محادثة فيه conversation_id بيفتح المحادثة', (tester) async {
    final chat = _FakeChat();
    await _pump(tester, [
      _row('chat_reply', conv: 'conv-1', req: 'req-1'),
    ], chat);
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(find.text('CHAT conv-1'), findsOneWidget);
    expect(chat.askedFor, isEmpty);
  });

  testWidgets('رد محادثة قديم من غير conversation_id بيدوّر على المحادثة', (
    tester,
  ) async {
    final chat = _FakeChat();
    await _pump(tester, [_row('chat_reply', req: 'req-9')], chat);
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(chat.askedFor, ['req-9']);
    expect(find.text('CHAT conv-from-request'), findsOneWidget);
  });

  testWidgets('رد محادثة قديم والبحث فشل: بيفتح الطلب بدل ما يبان ميت', (
    tester,
  ) async {
    final chat = _FakeChat(conversationId: null);
    await _pump(tester, [_row('chat_reply', req: 'req-9')], chat);
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(find.text('REQUEST req-9'), findsOneWidget);
  });

  testWidgets('إشعار دفع بيفتح صفحة الدفعات', (tester) async {
    await _pump(tester, [_row('payment_due', req: 'req-2')], _FakeChat());
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(find.text('PAYMENTS req-2'), findsOneWidget);
  });

  testWidgets('إشعار عرض بيفتح شاشة العرض', (tester) async {
    await _pump(tester, [_row('quote_sent', req: 'req-3')], _FakeChat());
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(find.text('QUOTE req-3'), findsOneWidget);
  });

  testWidgets('إشعار طلب عادي بيفتح الطلب', (tester) async {
    await _pump(tester, [
      _row('request_awaiting_customer', req: 'req-4'),
    ], _FakeChat());
    await tester.tap(find.text('عنوان'));
    await tester.pumpAndSettle();
    expect(find.text('REQUEST req-4'), findsOneWidget);
  });
}
