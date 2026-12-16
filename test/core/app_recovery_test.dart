// اختبارات التعافي: «جرّب تاني» بيعيد بناء الواجهة بس، و«إعادة تشغيل
// الشاشة» بيصفّر البيانات وبيرجع لنفس المكان.
//
// شغّله بـ: flutter test test/core/app_recovery_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_recovery.dart';

void main() {
  setUp(AppRecovery.resetForTest);

  test('جرّب تاني بيزود عدّاد الواجهة ومش بيلمس البيانات', () {
    final dataBefore = AppRecovery.dataEpoch.value;
    AppRecovery.rebuildUi();
    expect(AppRecovery.uiEpoch.value, 1);
    expect(AppRecovery.dataEpoch.value, dataBefore);
  });

  test('إعادة تشغيل الشاشة بتحفظ المكان وتصفّر البيانات', () {
    AppRecovery.noteLocation('/request/req-1/payments');
    AppRecovery.restartScreen();
    expect(AppRecovery.dataEpoch.value, 1);
    expect(AppRecovery.pendingLocation, '/request/req-1/payments');
    expect(AppRecovery.takePendingLocation(), '/request/req-1/payments');
    expect(AppRecovery.pendingLocation, isNull);
  });

  test('السبراش مش بيتسجل كمكان نرجعله', () {
    AppRecovery.noteLocation('/splash');
    expect(AppRecovery.lastLocation, '');
    AppRecovery.restartScreen();
    expect(AppRecovery.pendingLocation, isNull);
  });

  test('الضغط مرتين ورا بعض مش بيعمل إعادة تشغيل مرتين', () {
    AppRecovery.restartScreen();
    AppRecovery.restartScreen();
    expect(AppRecovery.dataEpoch.value, 1);
  });

  test('آخر مكان بيتحدث مع كل تنقّل', () {
    AppRecovery.noteLocation('/home');
    AppRecovery.noteLocation('/requests');
    expect(AppRecovery.lastLocation, '/requests');
  });
}
