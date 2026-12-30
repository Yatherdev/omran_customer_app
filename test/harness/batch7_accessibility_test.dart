import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/data/auth_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/auth/signup_screen.dart';
import 'package:omran/presentation/features/requests/requests_screen.dart';

import '../support/fonts.dart';
import 'support/harness.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

Map<String, dynamic> _row(String id) => <String, dynamic>{
      'id': id,
      'status': 'in_production',
      'draft': false,
      'categories': {'name_ar': 'المطبخ'},
      'order_number': 'ORD-2026-0412',
      'created_at': '2026-12-20T10:00:00Z',
    };

Widget _app({
  required String lang,
  required Size size,
  required Widget screen,
  List<Override> overrides = const <Override>[],
}) =>
    ProviderScope(
      overrides: [
        authFlagsProvider.overrideWith((ref) async => AuthFlags.fallback),
        ...overrides,
      ],
      child: MaterialApp.router(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(sizesFor(size)),
        debugShowCheckedModeBanner: false,
        routerConfig: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(path: '/', builder: (_, __) => screen),
            GoRoute(path: '/:rest*', builder: (_, __) => const SizedBox.shrink()),
          ],
        ),
      ),
    );

/// كل عقدة في شجرة الـsemantics بترتيب القراية (العمق الأول).
List<SemanticsNode> _nodes(SemanticsNode root) {
  final out = <SemanticsNode>[];
  void walk(SemanticsNode n) {
    out.add(n);
    n.visitChildren((c) {
      walk(c);
      return true;
    });
  }

  walk(root);
  return out;
}

String label0(SemanticsNode n) => n.getSemanticsData().label.trim();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final report = HarnessReport();
  setUpAll(loadAppFonts);

  final screens = <String, Widget Function()>{
    'signup': () => const SignupScreen(),
    'requests': () => const RequestsScreen(),
  };

  for (final entry in screens.entries) {
    for (final lang in <String>['ar', 'en']) {
      final name = 'a11y_${entry.key}_$lang';
      testWidgets(name, (tester) async {
        final handle = tester.ensureSemantics();
        await runAppCase(
          tester,
          report,
          name: name,
          lang: lang,
          size: const Size(390, 844),
          dataStrings: const <String>['المطبخ'],
          app: _app(
            lang: lang,
            size: size390,
            screen: entry.value(),
            overrides: [
              myRequestsProvider.overrideWith((ref) async => [_row('r1')]),
            ],
          ),
        );

        final root = tester.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
        if (root == null) {
          report.add(name, 'semantics', 'no semantics tree');
          handle.dispose();
          return;
        }
        final nodes = _nodes(root);
        var tappables = 0;

        // ١. كل عنصر بيتلمس لازم يكون له ليبل بلغة الشاشة.
        for (final n in nodes) {
          final actions = n.getSemanticsData().actions;
          final tappable = (actions & SemanticsAction.tap.index) != 0;
          final longPress = (actions & SemanticsAction.longPress.index) != 0;
          // ٠. الصور الزخرفية لازم تكون مستبعدة مش معلنة.
          if (n.getSemanticsData().flagsCollection.isImage && label0(n).isEmpty) {
            report.add(name, 'a11y_image_unlabeled',
                'image ${n.rect.size.width.toStringAsFixed(0)}x${n.rect.size.height.toStringAsFixed(0)} at ${n.rect.topLeft} id=${n.id} children=${n.childrenCount}');
          }
          if (!tappable && !longPress) continue;
          tappables++;
          final label = n.getSemanticsData().label.trim();
          if (label.isEmpty) {
            report.add(name, 'a11y_unlabeled',
                '${n.rect.size.width.toStringAsFixed(0)}x${n.rect.size.height.toStringAsFixed(0)} at ${n.rect.topLeft}');
            continue;
          }
          if (lang == 'en' && _arabic.hasMatch(label)) {
            report.add(name, 'a11y_label_language', label);
          }
          // ٢. إيماءة بس من غير بديل: لمسة طويلة من غير لمسة عادية.
          if (longPress && !tappable) {
            report.add(name, 'a11y_gesture_only', label);
          }
        }

        // ٣. ترتيب القراية لازم يمشي مع الترتيب البصري (RTL كمان).
        var lastTop = double.negativeInfinity;
        var lastX = double.negativeInfinity;
        for (final n in nodes) {
          if (n.rect.isEmpty) continue;
          final label = n.getSemanticsData().label.trim();
          if (label.isEmpty) continue;
          final top = n.rect.top;
          if (top < lastTop - 1) {
            report.add(name, 'a11y_order',
                'node above the previous one: "$label" at ${n.rect.topLeft}');
            break;
          }
          if ((top - lastTop).abs() <= 1) {
            // نفس السطر: الترتيب يمشي مع اتجاه الشاشة.
            final x = n.rect.left;
            final backwards = lang == 'ar' ? x > lastX + 1 : x < lastX - 1;
            if (backwards) {
              report.add(name, 'a11y_order',
                  'row order against direction: "$label" at ${n.rect.topLeft}');
              break;
            }
            lastX = x;
          } else {
            lastX = n.rect.left;
          }
          lastTop = top;
        }

        report.add(name, 'a11y_checked',
            'nodes ${nodes.length}, tappables $tappables');
        handle.dispose();
      });
    }
  }

  tearDownAll(() => report.write('batch7_accessibility'));
}

const Size size390 = Size(390, 844);
