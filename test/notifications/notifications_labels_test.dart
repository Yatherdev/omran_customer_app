// تسميات الوقت والعناوين في شاشة الإشعارات: مفيش «من ٠ ساعات»، مفيش تكرار
// «امبارح / امبارح»، والعنوان مابيتقصّش.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

String _iso(Duration ago) =>
    DateTime.now().subtract(ago).toUtc().toIso8601String();

Map<String, dynamic> _row({
  required int id,
  required String title,
  required Duration ago,
  String body = '',
}) =>
    <String, dynamic>{
      'id': id,
      'type': 'stage_published',
      'read_at': null,
      'created_at': _iso(ago),
      'payload': {'request_id': 'r1', 'title_ar': title, 'body_ar': body},
    };

Widget _host(List<Map<String, dynamic>> rows, Size size) => ProviderScope(
      overrides: [myNotificationsProvider.overrideWith((ref) async => rows)],
      child: MaterialApp(
        theme: buildAppTheme(
          Sizes(width: size.width, height: size.height, scale: 1, textScale: 1),
        ),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: NotificationsScreen(),
          ),
        ),
      ),
    );

void main() {
  testWidgets('وقت الصف: دلوقتي ودقايق وساعة، ومفيش صفر', (tester) async {
    await _loadFonts();
    const size = Size(390, 844);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(<Map<String, dynamic>>[
      _row(id: 3, title: 'وصل حالًا', ago: const Duration(seconds: 20)),
      _row(id: 2, title: 'من دقيقتين', ago: const Duration(minutes: 2)),
      _row(id: 1, title: 'من خمس دقايق', ago: const Duration(minutes: 5)),
      _row(id: 0, title: 'إشعار قديم', ago: const Duration(hours: 3)),
    ], size));
    await tester.pumpAndSettle();

    expect(find.text('دلوقتي'), findsOneWidget);
    expect(find.text('من دقيقتين'), findsWidgets);
    expect(find.text('من ٥ دقايق'), findsOneWidget);
    // الساعة الأخيرة بتعدّي، وبعدها الوقت نفسه — مش «من ٠ ساعات».
    expect(find.textContaining('من ٠'), findsNothing);
    expect(find.textContaining('ساعات'), findsNothing);
  });

  testWidgets('امبارح في الهيدر بس، مش كمان في وقت الصف', (tester) async {
    await _loadFonts();
    const size = Size(390, 844);
    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_host(<Map<String, dynamic>>[
      _row(id: 1, title: 'إشعار امبارح', ago: const Duration(days: 1, hours: 2)),
    ], size));
    await tester.pumpAndSettle();

    expect(find.text('إمبارح'), findsOneWidget);
    expect(find.text('امبارح'), findsNothing);
  });

  testWidgets('العنوان الطويل بيلفّ ومابيتقصّش', (tester) async {
    await _loadFonts();
    const size = Size(320, 568);
    await tester.binding.setSurfaceSize(size);
    const long = 'اتسجلت مرحلة التسليم في طلبك مع صورتين';
    await tester.pumpWidget(_host(<Map<String, dynamic>>[
      _row(id: 1, title: long, ago: const Duration(minutes: 3)),
    ], size));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final titleText = tester.widget<Text>(find.text(long));
    expect(titleText.maxLines, isNull);
    expect(titleText.overflow, isNot(TextOverflow.ellipsis));
    expect(find.textContaining('…'), findsNothing);
  });
}
