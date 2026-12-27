// شاشة الإشعارات: مجموعات بالأيام، أيقونة لكل نوع، نقطة لغير المقروء.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';

Future<void> _loadFonts() async {
  for (final s in <List<String>>[
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf'],
    ['NotoSansArabic', 'assets/fonts/NotoSansArabic-Bold.ttf'],
    ['Amiri', 'assets/fonts/Amiri-Bold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-ExtraBold.ttf'],
    ['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Black.ttf'],
  ]) {
    final loader = FontLoader(s[0]);
    loader.addFont(
      Future.value(ByteData.view(File(s[1]).readAsBytesSync().buffer)),
    );
    await loader.load();
  }
  // خط الأيقونات من SDK عن طريق FLUTTER_ROOT — مش مسار ثابت، عشان
  // الجولدن يبقى واحد على أي جهاز وعلى CI.
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter';
  final iconFont = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.view(iconFont.readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

// تواريخ ثابتة: الشاشة بترسم «النهارده/إمبارح» حسب الساعة الحالية، فالجولدن
// لازم يبقى على تواريخ قديمة عشان مايتغيّرش بكرة. حالات «دلوقتي» و«من ٥
// دقايق» و«النهارده/إمبارح» ليها اختبارات سلوك منفصلة.
String _at(String day, String time) => '${day}T$time:00Z';

final _rows = <Map<String, dynamic>>[
  {
    'id': 9,
    'type': 'stage_published',
    'read_at': null,
    'created_at': _at('2026-11-27', '10:41'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'اتسجلت مرحلة التسليم',
      'body_ar':
          'تم تسجيل مرحلة التسليم في طلبك مع صورتين. وطلبك بقى جاهز للتسليم، تقدر تحجز موعد استلام من صفحة الطلب.',
    },
  },
  {
    'id': 8,
    'type': 'chat_reply',
    'read_at': null,
    'created_at': _at('2026-11-27', '08:20'),
    'payload': {
      'conversation_id': 'c1',
      'request_id': 'r1',
      'count': 3,
      'title_ar': 'ردود جديدة من فريقنا',
      'body_ar': '٣ رسائل من فريقنا، آخرها: تمام، هنبدأ التنفيذ بكرة الصبح.',
    },
  },
  {
    'id': 7,
    'type': 'payment_paid',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-27', '06:05'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'تم استلام دفعتك',
      'body_ar': 'تم تأكيد الدفعة — شكراً لك.',
    },
  },
  {
    'id': 6,
    'type': 'quote_final',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-26', '14:30'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'عرضك النهائي جاهز',
      'body_ar': 'افتح العرض واعتمده لو مناسب.',
    },
  },
  {
    'id': 5,
    'type': 'inspection_done',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-26', '09:10'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'خلصنا معاينة طلبك',
      'body_ar':
          'بنحسب السعر النهائي على المقاسات اللي اتفقنا عليها، وهنبعتلك العرض.',
    },
  },
  {
    'id': 4,
    'type': 'refund_recorded',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-24', '16:45'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'تم استرداد مبلغ',
      'body_ar': 'اترد \u2066١٨,٦٠٠\u2069 ج.م: دفعة مكررة.',
    },
  },
  {
    'id': 3,
    'type': 'warranty_added',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-21', '11:00'),
    'payload': {
      'title_ar': 'الضمان اتسجل',
      'body_ar': 'مطبخ — ساري لحد ٢٠ ديسمبر ٢٠٣١.',
    },
  },
  {
    'id': 2,
    'type': 'request_in_production',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-18', '09:30'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'طلبك بدأ التنفيذ',
      'body_ar': 'بدأنا التنفيذ في الورشة، وهنحدّثك بكل مرحلة.',
    },
  },
  {
    'id': 1,
    'type': 'expert_assigned',
    'read_at': '2026-11-28T00:00:00Z',
    'created_at': _at('2026-11-13', '13:15'),
    'payload': {
      'request_id': 'r1',
      'title_ar': 'تم تعيين خبير لطلبك',
      'body_ar': 'فريقنا عيّن خبير يتابع معاك التفاصيل.',
    },
  },
];

void main() {
  for (final size in const [Size(390, 844), Size(320, 568)]) {
    testWidgets('الإشعارات ${size.width.toInt()}', (tester) async {
      await _loadFonts();
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myNotificationsProvider.overrideWith((ref) async => _rows),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: buildAppTheme(
              Sizes(
                width: size.width,
                height: size.height,
                scale: 1,
                textScale: 1,
              ),
            ),
            debugShowCheckedModeBanner: false,
            home: MediaQuery(
              data: MediaQueryData(size: size),
              child: const NotificationsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          size.width == 390
              ? '../goldens/notifications_screen.png'
              : '../goldens/notifications_screen_320.png',
        ),
      );
    });
  }
}
