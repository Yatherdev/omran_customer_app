// اختبار سجل الأخطاء: كل خطأ لازم يتسجل بالشاشة والعملية والكود، والسجل
// ما يكبرش بلا حدود، والخطأ المتكرر في نفس الثانية ما يتكررش.
//
// شغّله بـ: flutter test test/core/app_error_reporter_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_error_reporter.dart';
import 'package:omran/core/app_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(AppErrorReporter.instance.resetForTest);

  test('الخطأ بيتسجل بالشاشة والعملية والكود', () {
    final failure = AppErrorReporter.instance.report(
      screen: 'transfer_screen',
      operation: 'load_deposit_payment',
      error: PostgrestException(message: 'slot_full', code: 'P0001'),
    );
    expect(failure.code, 'SLOT-FULL');
    final record = AppErrorReporter.instance.last!;
    expect(record.screen, 'transfer_screen');
    expect(record.operation, 'load_deposit_payment');
    expect(record.code, 'SLOT-FULL');
    expect(record.projectCode, 'slot_full');
    expect(AppErrorReporter.instance.lastCode, 'SLOT-FULL');
  });

  test('لو الشاشة مكتبتش اسمها بنستخدم آخر شاشة اتفتحت', () {
    AppErrorReporter.instance.enterScreen('/request/req-9/quotes');
    AppErrorReporter.instance.report(
      operation: 'load_quote',
      error: Exception('boom'),
    );
    expect(AppErrorReporter.instance.last!.screen, '/request/req-9/quotes');
  });

  test('نفس الخطأ مرتين ورا بعض بيتسجل مرة واحدة', () {
    final error = PostgrestException(message: 'booking_exists', code: 'P0001');
    AppErrorReporter.instance.report(operation: 'book_slot', error: error);
    AppErrorReporter.instance.report(operation: 'book_slot', error: error);
    expect(AppErrorReporter.instance.count, 1);
  });

  test('السجل بيحتفظ بآخر ٦٠ خطأ بس', () {
    for (var i = 0; i < 70; i++) {
      AppErrorReporter.instance.report(
        operation: 'op_$i',
        error: Exception('failure $i'),
      );
    }
    expect(AppErrorReporter.instance.count, 60);
    expect(AppErrorReporter.instance.last!.operation, 'op_69');
  });

  test('نص السجل فيه الكود والمكان عشان الدعم يلاقيه', () {
    AppErrorReporter.instance.report(
      screen: 'home_shell',
      operation: 'fetch_my_requests',
      error: PostgrestException(message: 'not_owner', code: 'P0001'),
    );
    final dump = AppErrorReporter.instance.dump();
    expect(dump, contains('home_shell'));
    expect(dump, contains('fetch_my_requests'));
    expect(dump, contains('OWNER'));
  });

  test('التفصيل التقني بيتخزن للسجل ومش بيتحط في الرسالة', () {
    final failure = AppErrorReporter.instance.report(
      operation: 'load',
      error: Exception('Postgres says: secret detail'),
    );
    expect(failure.message, isNot(contains('secret detail')));
    expect(AppErrorReporter.instance.last!.technical, contains('secret detail'));
  });

  test('الفشل المترجم بيتسجل زي ما هو', () {
    const failure = AppFailure(
      kind: AppFailureKind.offline,
      message: 'مفيش اتصال بالإنترنت. اتأكد من الشبكة وجرّب تاني.',
      code: 'NET',
    );
    final out = AppErrorReporter.instance.report(
      operation: 'load',
      failure: failure,
    );
    expect(out.code, 'NET');
    expect(AppErrorReporter.instance.last!.kind, AppFailureKind.offline);
  });
}
