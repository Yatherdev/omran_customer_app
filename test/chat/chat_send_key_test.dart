import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/chat_repository.dart';

void main() {
  group('مفتاح الرسالة الواحدة', () {
    test('نفس المفتاح لو الإرسال فشل واتعاد', () {
      var n = 0;
      final key = PendingSendKey(() => 'id-${++n}');
      final first = key.value;
      final retry = key.value;
      expect(retry, first, reason: 'إعادة المحاولة لازم تاخد نفس المفتاح');
      expect(n, 1, reason: 'المفتاح بيتولد مرة واحدة بس');
    });

    test('بعد النجاح المفتاح بيتصفّر والرسالة الجديدة تاخد مفتاح جديد', () {
      var n = 0;
      final key = PendingSendKey(() => 'id-${++n}');
      expect(key.value, 'id-1');
      key.clear();
      expect(key.value, 'id-2');
    });

    test('رسالتين ورا بعض من غير تصفير = رسالة واحدة', () {
      var n = 0;
      final key = PendingSendKey(() => 'id-${++n}');
      final a = key.value;
      final b = key.value;
      expect(a, b);
      expect(n, 1);
    });
  });
}
