import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/account/account_hub_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

class _FakeAccount implements AccountRepository {
  _FakeAccount({this.failWith});
  final AccountDeletionException? failWith;
  int deletes = 0;

  @override
  Future<void> deleteAccount() async {
    deletes++;
    if (failWith != null) throw failWith!;
  }

  @override
  Future<String> fetchWorkshopPhone() async => '01507116315';

  @override
  Future<String> fetchWorkshopPhone2() async => '01065757773';

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeAuth implements AuthRepository {
  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _app({
  required String lang,
  required _FakeAccount account,
}) =>
    ProviderScope(
      overrides: [
        profileProvider.overrideWith((ref) async => <String, dynamic>{
              'full_name': 'Yasmin Adel',
              'phone': '01012345678',
            }),
        accountRepositoryProvider.overrideWith((ref) => account),
        authRepositoryProvider.overrideWith((ref) => _FakeAuth()),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(const Size(390, 844))),
        home: const AccountHubScreen(),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  for (final lang in <String>['ar', 'en']) {
    testWidgets('cancelling the deletion dialog deletes nothing, $lang',
        (tester) async {
      final account = _FakeAccount();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(lang: lang, account: account));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
      final deleteRow = find.text(l10n.deleteAccount);
      if (deleteRow.evaluate().isEmpty) {
        await tester.scrollUntilVisible(deleteRow, 250,
            scrollable: find.byType(Scrollable).first);
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('delete_$lang', 'row', 'found ${deleteRow.evaluate().length}');
      expect(deleteRow, findsWidgets);

      await tester.tap(deleteRow.first);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      // إلغاء: نقفل الدايلوج من بره.
      await tester.tapAt(const Offset(5, 5));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('delete_$lang', 'cancelled', 'deletes ${account.deletes}');
      expect(account.deletes, 0);
    });

    testWidgets('confirming the deletion calls it exactly once, $lang',
        (tester) async {
      final account = _FakeAccount();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(lang: lang, account: account));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
      if (find.text(l10n.deleteAccount).evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text(l10n.deleteAccount), 250,
            scrollable: find.byType(Scrollable).first);
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(find.text(l10n.deleteAccount).first);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      // زرار التأكيد جوه الدايلوج: آخر واحد بالنص ده.
      await tester.tap(find.text(l10n.deleteAccount).last);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      report.add('delete_$lang', 'confirmed', 'deletes ${account.deletes}');
      expect(account.deletes, 1);
    });
  }

  tearDownAll(() => report.write('batch14_delete_account'));
}
