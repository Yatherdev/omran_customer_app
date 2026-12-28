// عدّادات «إيه اللي وصلنا منك» في حالة الانتظار: الأرقام من الرد نفسه،
// والصفر ما بيتكتبش (الصفر العربي-هندي شكله نقطة)، والكارت بيتشال لو مفيش أوض.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/presentation/features/journey/order_review_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Medium.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Black.ttf'],
  ]) {
    if (!File(s[1]).existsSync()) continue;
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

/// رد حالة الانتظار بنفس شكل `get_order_review_v2` بعد الإصلاح.
Map<String, dynamic> _waiting({required int rooms, required int photos}) =>
    <String, dynamic>{
      'review': null,
      'changes': <dynamic>[],
      'general_notes': <dynamic>[],
      'turnaround_hours': '48',
      'rooms': <dynamic>[
        for (var r = 0; r < rooms; r++)
          <String, dynamic>{
            'room_id': 'room-$r',
            'name': 'المطبخ',
            'sort': r,
            'notes': <dynamic>[],
            'photos': <dynamic>[
              for (var p = 0; p < photos; p++)
                <String, dynamic>{
                  'id': 'p$p',
                  'storage_path': 'r$r/p$p.jpg',
                  'sort': p,
                  'annotations': <dynamic>[],
                },
            ],
          },
      ],
    };

class _FakeJourney implements JourneyRepository {
  _FakeJourney(this.payload);

  final Map<String, dynamic> payload;

  @override
  Future<Map<String, dynamic>> review(String requestId) async => payload;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(WidgetTester tester, Map<String, dynamic> payload) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        realtimeClientProvider.overrideWithValue(null),
        journeyRepositoryProvider.overrideWith((ref) => _FakeJourney(payload)),
      ],
      child: MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
          const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
        ),
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              builder: (_, __) => const OrderReviewScreen(requestId: 'r1'),
            ),
            GoRoute(
              path: '/:rest*',
              builder: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('حالة الانتظار: العدّادات ١ قطعة و٣ صور', (tester) async {
    await _loadFonts();
    await _pump(tester, _waiting(rooms: 1, photos: 3));
    expect(find.text('إيه اللي وصلنا منك'), findsOneWidget);
    expect(find.text('١'), findsWidgets);
    expect(find.text('٣'), findsWidgets);
    // مفيش «٠» (نقطة) في أي مكان على الشاشة.
    expect(find.textContaining('٠'), findsNothing);
  });

  testWidgets('حالة الانتظار: مفيش أوض = مفيش كارت ومفيش أصفار',
      (tester) async {
    await _loadFonts();
    await _pump(tester, _waiting(rooms: 0, photos: 0));
    expect(find.text('إيه اللي وصلنا منك'), findsNothing);
    // مفيش «٠» (نقطة) في أي مكان.
    expect(find.textContaining('٠'), findsNothing);
  });
}
