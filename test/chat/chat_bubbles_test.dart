import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/presentation/features/chat/chat_widgets.dart';

ChatMessage _msg({
  required String body,
  bool mine = false,
  String kind = 'text',
  String? mediaPath,
}) =>
    ChatMessage(
      id: 'm1',
      conversationId: 'c1',
      senderId: mine ? 'me' : 'staff',
      kind: kind,
      body: body,
      mediaPath: mediaPath,
      createdAt: '2026-12-16T08:38:00Z',
      mine: mine,
    );

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  testWidgets('فقاعة رسالة من الخبير بتظهر بنصها', (tester) async {
    await tester.pumpWidget(_wrap(
      ChatMessageBubble(message: _msg(body: 'أهلاً أحمد، راجعت التصميم')),
    ));
    expect(find.text('أهلاً أحمد، راجعت التصميم'), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsNothing);
  });

  testWidgets('رسالتي أنا عليها علامة التسليم', (tester) async {
    await tester.pumpWidget(_wrap(
      ChatMessageBubble(message: _msg(body: 'تمام، ممكن نزوّد العمق؟', mine: true)),
    ));
    expect(find.text('تمام، ممكن نزوّد العمق؟'), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
  });

  testWidgets('سطر النظام بيتعرض في النص من غير فقاعة', (tester) async {
    await tester.pumpWidget(_wrap(
      ChatMessageBubble(
        message: _msg(body: 'تم تعيين الخبير أحمد على طلبك', kind: 'system'),
      ),
    ));
    expect(find.text('تم تعيين الخبير أحمد على طلبك'), findsOneWidget);
  });

  testWidgets('فاصل اليوم ومؤشر الكتابة', (tester) async {
    await tester.pumpWidget(_wrap(
      const Column(
        children: [
          ChatDatePill(label: 'النهاردة'),
          ChatTypingBubble(),
        ],
      ),
    ));
    expect(find.text('النهاردة'), findsOneWidget);
    expect(find.text('بيكتب…'), findsOneWidget);
  });

  testWidgets('سطر الحالة بيعرض الحالة ومدة الرد', (tester) async {
    await tester.pumpWidget(_wrap(
      const ChatStatusLine(status: 'waiting_customer', responseHours: 1),
    ));
    expect(find.text('مستنيين ردك'), findsOneWidget);
    expect(find.text('الرد عادةً في خلال ساعة'), findsOneWidget);
  });

  testWidgets('من غير مدة رد متظبطة السطر بيفضل الحالة بس', (tester) async {
    await tester.pumpWidget(_wrap(
      const ChatStatusLine(status: 'waiting_staff'),
    ));
    expect(find.text('مع الفريق'), findsOneWidget);
    expect(find.textContaining('الرد عادةً'), findsNothing);
  });

  testWidgets('شريط الكتابة فيه الحقل والكاميرا والمرفق', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(
      ChatComposer(
        controller: controller,
        sending: false,
        onChanged: (_) {},
        onSend: () {},
        onImage: () {},
        onFile: () {},
      ),
    ));
    expect(find.text('اكتب رسالتك...'), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsOneWidget);
    expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);
  });
}
