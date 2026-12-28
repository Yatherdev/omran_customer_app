// لينك سياسة الخصوصية: بيتفتح على الصفحة المنشورة فعلًا، والصف موجود في «حسابي».
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_links.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/account/account_hub_view.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('اللينك اللي بيتبعت للمتصفح هو الصفحة المنشورة', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        calls.add(call);
        return true;
      },
    );
    final opened = await openPrivacyPolicy();
    expect(opened, isTrue);
    expect(calls, isNotEmpty);
    expect(calls.first.arguments['url'], privacyPolicyUrl);
    expect(privacyPolicyUrl, 'https://yatherdev.github.io/omran-legal/');
  });

  testWidgets('«حسابي» فيه صف سياسة الخصوصية', (tester) async {
    var privacyTaps = 0;
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 900));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
          const Sizes(width: 390, height: 900, scale: 1, textScale: 1)),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: AccountHubView(
            name: 'أحمد',
            phone: '01000000000',
            whatsappNumber: '201000000000',
            language: 'العربية',
            onDetails: () {},
            onFinance: () {},
            onLanguage: () {},
            onPassword: () {},
            onWarranties: () {},
            onComplaint: () {},
            onAbout: () {},
            onReplacement: () {},
            onTerms: () {},
            onWhatsapp: () {},
            onCall: () {},
            onLogout: () {},
            onDelete: () {},
            onPrivacy: () => privacyTaps++,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
    await tester.ensureVisible(find.text('سياسة الخصوصية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سياسة الخصوصية'));
    await tester.pumpAndSettle();
    expect(privacyTaps, 1);

    // سطر تفاصيل الحذف اتشال من الشاشة، ومعناه بقى في دايلوج التأكيد.
    expect(find.textContaining('إيه اللي بيتمسح وإيه اللي بيفضل'), findsNothing);
  });
}
