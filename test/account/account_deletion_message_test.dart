// رسائل حذف الحساب: كل حالة ليها نص عربي مفهوم، ومفيش نص تقني بيوصل للعميل.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/account_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

FunctionException _fail(Object body) =>
    FunctionException(status: 409, details: body);

void main() {
  test('طلب مفتوح: رسالة بتقول إن الحذف بعد ما الطلبات تتقفل', () {
    final msg = deletionMessage(_fail(<String, dynamic>{'error': 'open_orders'}));
    expect(msg, contains('طلب لسه شغال'));
  });

  test('فشل مسح الملفات: رسالة بتطمن إن الحساب زي ما هو', () {
    final msg = deletionMessage(
        _fail(<String, dynamic>{'error': 'storage_failed', 'detail': 'x'}));
    expect(msg, contains('حسابك زي ما هو'));
  });

  test('مش مسجل دخول', () {
    final msg = deletionMessage(_fail(<String, dynamic>{'error': 'not_signed_in'}));
    expect(msg, contains('تسجل دخول'));
  });

  test('أي خطأ تاني: رسالة عامة من غير أي تفاصيل تقنية', () {
    final msg = deletionMessage(_fail(<String, dynamic>{'error': 'boom 500'}));
    expect(msg, contains('جرّب تاني'));
    expect(msg, isNot(contains('500')));
  });

  test('الاستثناء بيحمل الرسالة نفسها', () {
    const e = AccountDeletionException('رسالة');
    expect(e.toString(), 'رسالة');
  });
}
