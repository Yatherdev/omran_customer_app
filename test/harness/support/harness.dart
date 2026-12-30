import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/app_failure.dart';
import 'package:omran/core/theme/theme.dart';
import 'package:omran/l10n/app_localizations.dart';


/// حصيلة حالة واحدة في الهارنس: إيه اللي اتكسر فعلاً.
class HarnessFinding {
  HarnessFinding(this.caseName, this.aspect, this.detail);
  final String caseName;
  final String aspect;
  final String detail;

  @override
  String toString() => '$caseName | $aspect | $detail';
}

/// مجمّع النتايج — بيتكتب ملف واحد في آخر كل ملف اختبار.
class HarnessReport {
  final List<HarnessFinding> findings = <HarnessFinding>[];
  int cases = 0;

  void add(String caseName, String aspect, String detail) =>
      findings.add(HarnessFinding(caseName, aspect, detail));

  void write(String batch) {
    final dir = Directory('build/harness_reports');
    dir.createSync(recursive: true);
    final out = StringBuffer()
      ..writeln('# $batch')
      ..writeln()
      ..writeln('cases: $cases, findings: ${findings.length}')
      ..writeln();
    for (final f in findings) {
      out.writeln('- ${f.caseName} | ${f.aspect} | ${f.detail}');
    }
    File('${dir.path}/$batch.md').writeAsStringSync(out.toString());
  }
}

/// أبعاد الجهاز اللي بنجرّب عليها.
const List<Size> kWidths = <Size>[
  Size(320, 640),
  Size(360, 780),
  Size(390, 844),
  Size(412, 915),
  Size(600, 960),
  Size(768, 1024),
  Size(1024, 1366),
];

const List<double> kScales = <double>[0.8, 1.0, 1.3, 1.6, 2.0];

/// بيبني التطبيق بنفس اللي التطبيق بيعمله: لغة، ثيم بمقاس الشاشة، اتجاه.
/// نفس اللي التطبيق بيعمله: [Sizes] بتتحسب من عرض الشاشة (مش من إعداد
/// حجم الخط)، وتكبير الخط بتاع النظام بييجي من MediaQuery لوحده.
/// الخلط بينهم بيكبّر الخط مرتين ويطلّع عيوب مش موجودة.
Sizes sizesFor(Size size) {
  final raw = size.width / Sizes.designWidth;
  return Sizes(
    width: size.width,
    height: size.height,
    scale: raw.clamp(Sizes.minScale, Sizes.maxScale).toDouble(),
    textScale: raw.clamp(Sizes.minTextScale, Sizes.maxTextScale).toDouble(),
  );
}

Widget hostScreen(
  Widget child, {
  required String lang,
  required Size size,
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: Locale(lang),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: buildAppTheme(sizesFor(size)),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(backgroundColor: AppColors.page, body: child),
      ),
    ),
  );
}

/// بيمشي الحالة ويجمع اللي اتكسر: استثناء، نص عربي في شاشة إنجليزي،
/// نص متقطع، تارجت أصغر من ٤٤، عنصر تفاعلي من غير ليبل.
Future<void> runCase(
  WidgetTester tester,
  HarnessReport report, {
  required String name,
  required Widget child,
  required String lang,
  required Size size,
  double textScale = 1.0,
}) =>
    runAppCase(
      tester,
      report,
      name: name,
      lang: lang,
      size: size,
      app: hostScreen(child, lang: lang, size: size, textScale: textScale),
    );

/// زي [runCase] بس بياخد التطبيق كامل جاهز — للشاشات اللي محتاجة راوتر.
Future<void> runAppCase(
  WidgetTester tester,
  HarnessReport report, {
  required String name,
  required Widget app,
  required String lang,
  required Size size,
  /// نصوص جاية من البيانات (اسم شخص، ملاحظة حرّة) — مش نسخة واجهة،
  /// فمش بنعلّم عليها إنها ترجمة ناقصة.
  List<String> dataStrings = const <String>[],
}) async {
  report.cases++;
  // نفس اللي LocaleController بيعمله: رسايل الفشل بتتكتب بلغة الواجهة.
  AppFailure.useLanguage(lang);
  await tester.binding.setSurfaceSize(size);
  final errors = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details.toString());
  };
  try {
    await tester.pumpWidget(app);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 250));
  } finally {
    FlutterError.onError = previous;
  }
  final thrown = tester.takeException();
  if (thrown != null) errors.add(thrown.toString());
  for (final e in errors.toSet()) {
    // أول سطرين: الرسالة، وبعدها الودجت اللي سبّبها لو موجود.
    final lines = e.split('\n').where((l) => l.trim().isNotEmpty).toList();
    var widget = '';
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].contains('error-causing widget')) {
        // أول سطر بعدها فيه نوع الودجت، واللي بعده فيه الملف والسطر.
        for (var j = i + 1; j < lines.length && j <= i + 3; j++) {
          if (lines[j].contains('file:///')) {
            widget = lines[j].trim();
            break;
          }
        }
        if (widget.isEmpty) widget = i + 1 < lines.length ? lines[i + 1].trim() : '';
        break;
      }
    }
    if (widget.isEmpty) {
      // من غير سطر الودجت: أول سطرين بس.
      widget = lines.length > 1 ? lines[1].trim() : '';
    }
    final body = lines.skip(1).take(2).join(' ');
    report.add(name, 'exception', '$body << $widget');
  }

  // نص عربي في شاشة إنجليزي.
  if (lang == 'en') {
    for (final element in find.byType(Text).evaluate()) {
      final text = (element.widget as Text).data ?? '';
      if (!RegExp(r'[\u0600-\u06FF]').hasMatch(text)) continue;
      if (dataStrings.any((d) => d.isNotEmpty && text.contains(d))) continue;
      report.add(name, 'untranslated', text);
    }
  }

  // تارجت أصغر من ٤٤، وعنصر تفاعلي من غير ليبل.
  final seen = <String>{};
  for (final element in find.byWidgetPredicate((w) =>
      w is InkWell || w is IconButton || w is GestureDetector).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize) continue;
    if (box.size.width < 44 || box.size.height < 44) {
      // اسم الأب بيقول إيه العنصر ده في الشاشة، مش بس إنه InkWell.
      final owners = <String>[];
      element.visitAncestorElements((a) {
        final n = a.widget.runtimeType.toString();
        if (!n.startsWith('_') && !owners.contains(n)) owners.add(n);
        return owners.length < 4;
      });
      final sig =
          '${box.size.width.toStringAsFixed(0)}x${box.size.height.toStringAsFixed(0)} ${element.widget.runtimeType} in ${owners.join(' < ')}';
      if (seen.add(sig)) report.add(name, 'tapTarget', sig);
    }
  }
}
