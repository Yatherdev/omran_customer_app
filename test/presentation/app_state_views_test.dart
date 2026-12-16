// اختبار الحالات الموحدة: الرسالة اللي بتظهر في كل حالة، والزرار اللي
// بيشتغل، والكود اللي بيتعرض مع الفشل.
//
// شغّله بـ: flutter test test/presentation/app_state_views_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/presentation/widgets/app_state_views.dart';

Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

const slotFull = AppFailure(
  kind: AppFailureKind.conflict,
  message: 'الميعاد ده اتملى. اختار ميعاد تاني.',
  code: 'SLOT-FULL',
  projectCode: 'slot_full',
  retryable: true,
);

void main() {
  group('حالة التحميل', () {
    testWidgets('بتعرض سبينر وسطر اختياري', (tester) async {
      await tester.pumpWidget(host(const AppLoadingView(label: 'بنجهّز طلبك')));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('بنجهّز طلبك'), findsOneWidget);
    });
  });

  group('مفيش بيانات', () {
    testWidgets('بتعرض العنوان والوصف والزرار', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        host(
          AppEmptyView(
            title: 'مفيش إشعارات',
            message: 'أول ما يحصل جديد هتلاقيه هنا',
            actionLabel: 'تحديث',
            onAction: () => tapped++,
          ),
        ),
      );
      expect(find.text('مفيش إشعارات'), findsOneWidget);
      expect(find.text('أول ما يحصل جديد هتلاقيه هنا'), findsOneWidget);
      await tester.tap(find.text('تحديث'));
      expect(tapped, 1);
    });
  });

  group('فشل التحميل', () {
    testWidgets('بتعرض «حصلت مشكلة» والرسالة والكود', (tester) async {
      await tester.pumpWidget(
        host(AppErrorView(failure: slotFull, onRetry: () {})),
      );
      expect(find.text('حصلت مشكلة'), findsOneWidget);
      expect(find.text('الميعاد ده اتملى. اختار ميعاد تاني.'), findsOneWidget);
      expect(find.text('كود: SLOT-FULL'), findsOneWidget);
      expect(find.text('جرّب تاني'), findsOneWidget);
    });

    testWidgets('الزرار بينادي onRetry', (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        host(AppErrorView(failure: slotFull, onRetry: () => retried++)),
      );
      await tester.tap(find.text('جرّب تاني'));
      expect(retried, 1);
    });

    testWidgets('فشل مش بيقبل إعادة المحاولة مش بيظهر فيه زرار', (tester) async {
      const failure = AppFailure(
        kind: AppFailureKind.permission,
        message: 'مش مسموح لك بالإجراء ده.',
        code: 'PERM',
        retryable: false,
      );
      await tester.pumpWidget(
        host(AppErrorView(failure: failure, onRetry: () {})),
      );
      expect(find.text('جرّب تاني'), findsNothing);
      expect(find.text('كود: PERM'), findsOneWidget);
    });

    testWidgets('من غير failure بتعرض العنوان والرسالة اليدويين', (tester) async {
      await tester.pumpWidget(
        host(
          const AppErrorView(
            title: 'مش قادرين نحمّل طلباتك',
            message: 'جرّب تاني بعد شوية',
            onRetry: null,
          ),
        ),
      );
      expect(find.text('مش قادرين نحمّل طلباتك'), findsOneWidget);
      expect(find.text('جرّب تاني بعد شوية'), findsOneWidget);
    });
  });

  group('مفيش نت', () {
    testWidgets('بتعرض رسالة الشبكة وزرار المحاولة', (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        host(AppOfflineView(onRetry: () => retried++)),
      );
      expect(find.text('مفيش اتصال بالإنترنت'), findsOneWidget);
      await tester.tap(find.text('جرّب تاني'));
      expect(retried, 1);
    });
  });

  group('الويدجت الموزّع', () {
    testWidgets('بيختار الشكل الصح لكل حالة', (tester) async {
      await tester.pumpWidget(
        host(const AppStateView(state: AppViewState.loading)),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        host(const AppStateView(state: AppViewState.empty, title: 'فاضي')),
      );
      expect(find.text('فاضي'), findsOneWidget);

      await tester.pumpWidget(
        host(const AppStateView(
          state: AppViewState.error,
          failure: slotFull,
        )),
      );
      expect(find.text('كود: SLOT-FULL'), findsOneWidget);

      await tester.pumpWidget(
        host(const AppStateView(state: AppViewState.offline)),
      );
      expect(find.text('مفيش اتصال بالإنترنت'), findsOneWidget);
    });
  });

  group('الفشل الصغير جوه كارت', () {
    testWidgets('بيعرض الرسالة والكود والزرار', (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        host(
          AppInlineError(
            failure: slotFull,
            onRetry: () => retried++,
          ),
        ),
      );
      expect(find.text('الميعاد ده اتملى. اختار ميعاد تاني.'), findsOneWidget);
      expect(find.text('كود: SLOT-FULL'), findsOneWidget);
      await tester.tap(find.text('جرّب تاني'));
      expect(retried, 1);
    });
  });
}
