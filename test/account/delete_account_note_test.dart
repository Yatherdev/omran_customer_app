// جملة دايلوج حذف الحساب: «سياسة الخصوصية» لينك بيتفتح على نفس الصفحة
// المنشورة اللي صف «سياسة الخصوصية» بيفتحها.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_links.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/presentation/features/account/delete_account_note.dart';

import '../support/fonts.dart';
import 'package:omran/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('الضغط على «سياسة الخصوصية» بيفتح الصفحة المنشورة', (tester) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        calls.add(call);
        return true;
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        null,
      );
    });

    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(
          const Sizes(width: 390, height: 844, scale: 1, textScale: 1)),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: DeleteAccountNote(onPrivacy: () => openPrivacyPolicy()),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('هيتشال حسابك وبياناتك الشخصية', findRichText: true),
      findsOneWidget,
    );

    await tester.tapOnText(find.textRange.ofSubstring('سياسة الخصوصية'));
    await tester.pumpAndSettle();

    expect(calls, isNotEmpty);
    expect(calls.first.arguments['url'], privacyPolicyUrl);
  });
}
