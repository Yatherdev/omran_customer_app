// عارض الصور: يتفتح على الصورة اللي اتضغطت، يعدّ، ويقفل.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_photo_viewer.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _host(List<String> urls, {int initial = 0}) => MaterialApp(
  locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: buildAppTheme(
    const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () =>
              openPhotoViewer(context, urls: urls, initial: initial),
          child: const Text('افتح'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('بيعدّ الصور ويقفل بالضغط', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String>['a', 'b', 'c'], initial: 1));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    // العدّاد على الصورة التانية.
    expect(find.text('٢ من ٣'), findsOneWidget);

    // الضغط على الخلفية بيقفل. (الضغطة بتستنى مدة الدبل تاب الأول.)
    await tester.tapAt(const Offset(195, 700));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('٢ من ٣'), findsNothing);
    expect(find.text('افتح'), findsOneWidget);
  });

  testWidgets('بيتقفل بزرار الإغلاق، وصورة واحدة من غير عدّاد', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_host(<String>['a']));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    expect(find.text('١ من ١'), findsNothing);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.text('افتح'), findsOneWidget);
  });
}
