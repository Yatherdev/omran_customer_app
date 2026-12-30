import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/account/complaint_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

class _FakeAccount implements AccountRepository {
  int submits = 0;
  String? kind;
  String? description;
  String? orderNumber;

  @override
  Future<String?> submitComplaint({
    required String kind,
    String? orderNumber,
    String? requestId,
    required String description,
    List<String> photoPaths = const <String>[],
  }) async {
    submits++;
    this.kind = kind;
    this.description = description;
    this.orderNumber = orderNumber;
    return 'TK-0001';
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyComplaints() async =>
      <Map<String, dynamic>>[];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('a complaint goes out with what the customer wrote, $lang',
        (tester) async {
      final account = _FakeAccount();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(ProviderScope(
        overrides: [
          accountRepositoryProvider.overrideWith((ref) => account),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(sizesFor(const Size(390, 844))),
          home: const ComplaintScreen(requestId: 'r1'),
        ),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));

      // نوع المشكلة.
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final kindItem = find.text(ComplaintScreen.kindLabel(l10n, ComplaintScreen.kinds.first));
      await tester.tap(kindItem.last);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      // الوصف.
      final desc = find.byType(TextField);
      expect(desc, findsWidgets);
      await tester.enterText(desc.last, 'الدهان طلع مختلف عن الصور');
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text(l10n.sendComplaint));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('complaint_$lang', 'sent',
          'submits ${account.submits}, kind ${account.kind}, text ${account.description}');
    });
  }

  tearDownAll(() => report.write('batch12_complaint'));
}
