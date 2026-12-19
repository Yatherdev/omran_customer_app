// اختبار مؤشر الأوفلاين: العلامة بتتولّع لما طلب يفشل بسبب الشبكة،
// والشريط في الهيدر بيظهر معاها، وبيختفي أول ما طلب يرجّع رد.
//
// شغّله بـ: flutter test test/core/offline_status_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/offline_status.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/widgets/app_header.dart';

const _stripText = 'مفيش اتصال — جرّب تاني';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(
      const Sizes(width: 412, height: 844, scale: 1, textScale: 1),
    ),
    home: Scaffold(
      body: Directionality(textDirection: TextDirection.rtl, child: child),
    ),
  );
}

void main() {
  tearDown(OfflineStatus.instance.reset);

  testWidgets('الشريط بيظهر مع فشل الشبكة وبيختفي مع أول رد', (tester) async {
    await tester.pumpWidget(_wrap(const AppHeader(title: 'طلباتي')));
    expect(find.text(_stripText), findsNothing);

    OfflineStatus.instance.markOffline();
    await tester.pump();
    expect(find.text(_stripText), findsOneWidget);

    OfflineStatus.instance.markOnline();
    await tester.pump();
    expect(find.text(_stripText), findsNothing);
  });

  test('العلامة بتتبلّغ مرة واحدة لما تتغيّر', () {
    var notified = 0;
    void listener() => notified++;
    OfflineStatus.instance.addListener(listener);
    addTearDown(() => OfflineStatus.instance.removeListener(listener));

    OfflineStatus.instance.markOffline();
    OfflineStatus.instance.markOffline();
    expect(notified, 1);
    expect(OfflineStatus.instance.offline, isTrue);

    OfflineStatus.instance.markOnline();
    expect(notified, 2);
    expect(OfflineStatus.instance.offline, isFalse);
  });
}
