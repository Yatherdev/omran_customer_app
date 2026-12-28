// التنقل من تاب «حسابي» لصفحة «حسابي المالي» (صفحة بره الـshell) —
// ده المسار اللي كان بيرمي:
// '!_keyReservation.contains(key)' في navigator.dart.
//
// الشكل هنا نفس شكل راوتر التطبيق: StatefulShellRoute.indexedStack بأربع
// تابات، وصفحة الحساب المالي راوت مستقل فوقهم، وrefreshListenable بيصحّى
// الراوتر (زي تغيّر البروفايل/الجلسة) والصفحة المدفوعة فوق الستاك.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/l10n/app_localizations.dart';

Widget _page(String name) =>
    Scaffold(body: Center(child: Text(name)));

GoRouter _router(ValueNotifier<int> notifier) => GoRouter(
      navigatorKey: GlobalKey<NavigatorState>(),
      initialLocation: '/account',
      refreshListenable: notifier,
      redirect: (context, state) => null,
      routes: <RouteBase>[
        GoRoute(
          path: '/account/finance',
          builder: (_, __) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text('finance'),
                  Builder(
                    builder: (ctx) => TextButton(
                      onPressed: () => ctx.push('/requests'),
                      child: const Text('افتح طلباتي'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/account/password',
          builder: (_, __) => _page('password'),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: shell.goBranch,
              destinations: const <NavigationDestination>[
                NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
                NavigationDestination(icon: Icon(Icons.list), label: 'طلباتي'),
                NavigationDestination(icon: Icon(Icons.chat), label: 'المحادثات'),
                NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
              ],
            ),
          ),
          branches: <StatefulShellBranch>[
            StatefulShellBranch(routes: <RouteBase>[
              GoRoute(path: '/home', builder: (_, __) => _page('home')),
            ]),
            StatefulShellBranch(routes: <RouteBase>[
              GoRoute(path: '/requests', builder: (_, __) => _page('requests')),
            ]),
            StatefulShellBranch(routes: <RouteBase>[
              GoRoute(path: '/chat', builder: (_, __) => _page('chat')),
            ]),
            StatefulShellBranch(routes: <RouteBase>[
              GoRoute(
                path: '/account',
                builder: (_, __) => Center(
                  child: Builder(
                    builder: (ctx) => TextButton(
                      onPressed: () => ctx.push('/account/finance'),
                      child: const Text('حسابي المالي'),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ],
    );

void main() {
  testWidgets('حسابي ← حسابي المالي ← رجوع ← دخول تاني: مفيش crash',
      (tester) async {
    final notifier = ValueNotifier<int>(0);
    final router = _router(notifier);
    addTearDown(notifier.dispose);

    await tester.pumpWidget(MaterialApp.router(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('حسابي المالي'), findsOneWidget);

    // أول دخول.
    await tester.tap(find.text('حسابي المالي'));
    await tester.pumpAndSettle();
    expect(find.text('finance'), findsOneWidget);

    // الراوتر بيتصحّى والصفحة المدفوعة لسه فوق الستاك.
    notifier.value++;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('finance'), findsOneWidget);

    // رجوع، ودخول تاني.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('حسابي المالي'), findsOneWidget);
    notifier.value++;
    await tester.pumpAndSettle();

    await tester.tap(find.text('حسابي المالي'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('finance'), findsOneWidget);

    // وتبديل تاب والصفحة مفتوحة.
    router.go('/chat');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('فتح تاب بمسار داخل الـshell بالـgo: مفيش crash', (tester) async {
    final notifier = ValueNotifier<int>(0);
    final router = _router(notifier);
    addTearDown(notifier.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حسابي المالي'));
    await tester.pumpAndSettle();
    expect(find.text('finance'), findsOneWidget);

    // «طلباتي» تاب: بيتفتح بـgo (تبديل تاب) مش push.
    router.go('/requests');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('requests'), findsOneWidget);
  });

  test('مفيش push لمسار تاب داخل الـshell في الكود', () {
    // push لمسار تاب بيحط الـshell في الستاك مرتين → نفس المفتاح مرتين →
    // Navigator بيرمي !_keyReservation.contains(key).
    final tabs = <String>['/home', '/requests', '/chat', '/account'];
    final hits = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      for (final tab in tabs) {
        if (RegExp("push(Once)?\\([^)]*'$tab'").hasMatch(src)) {
          hits.add('${f.path} → $tab');
        }
      }
    }
    expect(hits, isEmpty,
        reason: 'استخدم context.go للتابات بدل push: $hits');
  });

  testWidgets('push لمسار تاب = نفس المفتاح مرتين (سبب الكراش)', (tester) async {
    final notifier = ValueNotifier<int>(0);
    final router = _router(notifier);
    addTearDown(notifier.dispose);
    // بنلم أي خطأ بيطلع في الشجرة، لأن الـNavigator لما يرمي بيطلع بعده
    // أخطاء تانية من تفكيك الشجرة.
    final errors = <String>[];
    final original = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      errors.add(d.exceptionAsString());
    };
    addTearDown(() => FlutterError.onError = original);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حسابي المالي'));
    await tester.pumpAndSettle();
    expect(find.text('افتح طلباتي'), findsOneWidget);

    await tester.tap(find.text('افتح طلباتي'));
    await tester.pumpAndSettle();
    while (tester.takeException() != null) {}

    // نفس خطأ الفيديو بالحرف: navigator.dart:4029.
    expect(
      errors.any((e) => e.contains('navigator.dart') && e.contains('4029')),
      isTrue,
      reason: 'المتوقع assertion الـNavigator، اللي جه: $errors',
    );
  });
}
