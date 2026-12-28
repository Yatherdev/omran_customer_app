// كل الشاشات على ٣٩٠ و٣٢٠، بخط ١٫٠ و١٫٣: مفيش overflow في أي واحدة.
//
// الحارس ده بيقفل الباب على أي مقاس خط جديد يكسر شاشة: الشاشات اللي محتاجة
// داتا بتتغطى بمزوّدين وهميين، والباقي بيتشغّل زي ما هو.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/data/chat_repository.dart';
import 'package:omran/data/finance_repository.dart';
import 'package:omran/data/journey_repository.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/data/realtime.dart';
import 'package:omran/data/warranty_repository.dart';
import 'package:omran/presentation/features/account/about_legal_screens.dart';
import 'package:omran/presentation/features/account/language_screen.dart';
import 'package:omran/presentation/features/account/receipts_screen.dart';
import 'package:omran/presentation/features/account/warranties_screen.dart';
import 'package:omran/presentation/features/auth/forgot_screen.dart';
import 'package:omran/presentation/features/auth/login_screen.dart';
import 'package:omran/presentation/features/auth/signup_screen.dart';
import 'package:omran/presentation/features/auth/success_screen.dart';
import 'package:omran/presentation/features/chat/conversations_screen.dart';
import 'package:omran/presentation/features/finance/finance_screen.dart';
import 'package:omran/presentation/features/journey/production_data.dart';
import 'package:omran/presentation/features/journey/stage_detail_screen.dart';
import 'package:omran/presentation/features/notifications/notifications_screen.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';
import 'package:omran/l10n/app_localizations.dart';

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
  final iconFont = File(
    '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.view(iconFont.readAsBytesSync().buffer)),
    );
    await loader.load();
  }
}

class _FakeJourney implements JourneyRepository {
  @override
  Future<Map<String, dynamic>> stages(String requestId) async =>
      <String, dynamic>{
        'order_number': 'OM-001170',
        'lead_days': 30,
        'elapsed_days': 4,
        'delivery_date': '2027-01-21',
        'records': <Map<String, dynamic>>[
          <String, dynamic>{
            'stage_key': 'manufacturing',
            'happened_on': '2026-12-22',
            'expected_on': '2027-01-05',
            'note': 'قص الخشب وتركيب الهيكل جوه الورشة، والدهان الأول خلص',
            'photos': const <Map<String, dynamic>>[],
          },
        ],
      };
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakePayments implements PaymentRepository {
  @override
  Future<String> fetchOrderNumber(String requestId) async => 'OM-001170';
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _order = FinanceRequestRow(
  requestId: 'r1',
  orderNumber: 'OM-001164',
  status: 'active',
  titleAr: 'مطبخ',
  roomsCount: 1,
  totalEgp: 1250000,
  paidEgp: 0,
  remainingEgp: 1250000,
  dueNowEgp: 1250000,
  dueNowCount: 1,
  nextDueKind: 'deposit',
);

final _finance = FinanceSnapshot(
  contractedEgp: 1250000,
  paidEgp: 0,
  remainingEgp: 1250000,
  dueNowEgp: 1250000,
  dueNowCount: 1,
  requests: const [_order],
  recentPayments: const <FinancePaymentRow>[],
  paymentsCount: 0,
  receiptsCount: 0,
);

const _warranty = SectionWarranty(
  id: 'w1',
  requestId: 'r1',
  orderNumber: 'OM-001164',
  titleAr: 'مطبخ',
  months: 60,
  startsOn: '2026-12-20',
  endsOn: '2031-12-20',
  daysLeft: 1780,
  state: WarrantyState.active,
);

const _liveOrder = <String, dynamic>{
  'id': 'r1',
  'status': 'in_production',
  'draft': false,
  'categories': {'name_ar': 'مطبخ'},
};

List<Override> _overrides(Widget screen) => <Override>[
  financeProvider.overrideWith((ref) async => _finance),
  myWarrantiesProvider.overrideWith((ref) async => <SectionWarranty>[_warranty]),
  profileProvider.overrideWith((ref) async => <String, dynamic>{
        'full_name': 'أحمد ياسر',
        'phone': '01000000000',
      }),
  myRequestsProvider.overrideWith((ref) async => <Map<String, dynamic>>[_liveOrder]),
  unreadNotificationsProvider.overrideWith((ref) async => 2),
  orderThreadsProvider.overrideWith(
    (ref) async => const <OrderThread>[
      OrderThread(
        requestId: 'r1',
        orderNumber: 'OM-001033',
        title: 'مطبخ',
        requestStatus: 'in_production',
        expertName: 'م. كريم',
      ),
    ],
  ),
  myNotificationsProvider.overrideWith(
    (ref) async => <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'n1',
        'title': 'اتحدّثت مرحلة في طلبك',
        'body': 'المرحلة الجديدة جاهزة، تقدر تشوف الصور والملاحظات',
        'created_at': '2026-12-22T10:00:00Z',
        'read_at': null,
        'request_id': 'r1',
      },
    ],
  ),
  journeyRepositoryProvider.overrideWith((ref) => _FakeJourney()),
  paymentRepositoryProvider.overrideWith((ref) => _FakePayments()),
  realtimeClientProvider.overrideWithValue(null),
  stageImageBuilderProvider.overrideWithValue(
    (url) => const ColoredBox(color: Color(0xFFE8E0D4)),
  ),
  stagePhotoUrlsProvider.overrideWith((ref, args) async => <String>[]),
];

Widget _host(Widget screen, Size size, double scale) => ProviderScope(
      overrides: _overrides(screen),
      child: MaterialApp(
        locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(
          Sizes(width: size.width, height: size.height, scale: 1, textScale: scale),
        ),
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Material(
            color: Colors.transparent,
            child: Directionality(textDirection: TextDirection.rtl, child: screen),
          ),
        ),
      ),
    );

void main() {
  final screens = <String, Widget>{
    'طلباتي': const RequestsScreen(),
    'المحادثات': const ConversationsScreen(),
    'الإشعارات': const NotificationsScreen(),
    'حسابي المالي': const FinanceScreen(),
    'الإيصالات': const ReceiptsScreen(),
    'ضماناتي': const WarrantiesScreen(),
    'صفحة المرحلة': const StageDetailScreen(requestId: 'r1', stageKey: 'manufacturing'),
    'دخول': const LoginScreen(),
    'تسجيل': const SignupScreen(),
    'نسيت كلمة السر': const ForgotScreen(),
    'تم التسجيل': const SuccessScreen(email: 'a@b.com'),
    'عن عمران': const AboutScreen(),
    'اللغة': const LanguageScreen(),
  };

  for (final entry in screens.entries) {
    for (final size in const [Size(390, 844), Size(320, 568)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          '${entry.key} ${size.width.toInt()} @$scale',
          (tester) async {
            await _loadFonts();
            await tester.binding.setSurfaceSize(size);
            await tester.pumpWidget(_host(entry.value, size, scale));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
