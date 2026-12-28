// شاشة الشكوى: الدايلوج بعد الإرسال بيقول «تمام» (مش «ابعت الشكوى»)،
// والفورم بيتصفّر، وقايمة «شكاويك» بتتحدّث فورًا بالشكوى الجديدة.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/presentation/features/account/complaint_screen.dart';
import 'package:omran/widgets/omran_dialogs.dart';
import 'package:omran/l10n/app_localizations.dart';

class _FakeAccount implements AccountRepository {
  int submits = 0;
  final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];

  @override
  Future<String?> submitComplaint({
    required String kind,
    String? orderNumber,
    String? requestId,
    required String description,
    List<String> photoPaths = const <String>[],
  }) async {
    submits++;
    rows.add(<String, dynamic>{
      'id': 'c$submits',
      'ticket_no': 'CT-000$submits',
      'kind': kind,
      'status': 'open',
      'description': description,
    });
    return 'CT-000$submits';
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyComplaints() async =>
      List<Map<String, dynamic>>.from(rows);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('إرسال شكوى: «تمام»، الفورم بيتصفّر، والقايمة بتتحدّث',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    // خطوط التست مربعة فالنص بيعمل overflow مش موجود على الجهاز.
    final original = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      if (d.exceptionAsString().contains('overflowed')) return;
      original?.call(d);
    };
    addTearDown(() => FlutterError.onError = original);
    final account = _FakeAccount();
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          accountRepositoryProvider.overrideWith((ref) => account),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(
            const Sizes(width: 390, height: 844, scale: 1, textScale: 1),
          ),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: ComplaintScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // النوع + الوصف (١٠ حروف على الأقل).
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('المقاسات غلط').last);
    await tester.pump(const Duration(milliseconds: 400));
    // كل خانات النص: رقم الطلب (اختياري) والوصف.
    final fields = find.byType(TextField);
    for (var i = 0; i < fields.evaluate().length; i++) {
      await tester.enterText(
          find.byType(TextField).at(i), 'المقاس اللي وصل مش زي اللي طلبته');
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('ابعت الشكوى'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // الدايلوج: عنوان «تم إرسال شكوتك» وزرار «تمام».
    expect(find.text('تم إرسال شكوتك'), findsOneWidget);
    // الزرار من عيلة أزرار عمران (مش Material خام).
    expect(find.widgetWithText(OmranDialog, 'تمام'), findsOneWidget);

    await tester.tap(find.text('تمام'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(account.submits, 1);
    // الفورم اتصفّر.
    for (final element in find.byType(TextField).evaluate()) {
      final field = element.widget as TextField;
      expect(field.controller?.text ?? '', isEmpty);
    }
    // والقايمة فيها الشكوى الجديدة بحالتها.
    expect(find.text('شكاويك'), findsOneWidget);
    expect(find.textContaining('CT-0001'), findsOneWidget);
    expect(find.text('مفتوحة'), findsOneWidget);
  });
}
