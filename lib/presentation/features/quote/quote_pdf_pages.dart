import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';

/// عرض محتوى صفحة A4 بعد هوامش ٢٠مم (٥٩٥٫٢٨ − ٢×٥٦٫٧).
const double kQuotePdfContentWidth = 482;

/// ارتفاع محتوى A4 بعد نفس الهوامش.
const double kQuotePdfContentHeight = 728;

/// هامش الصفحة في الـPDF بالـpt (٢٠مم).
const double kQuotePdfMarginPt = 56.7;

/// المسافة بين آخر بلوك والفوتر، بالبكسل في صورة الورقة.
const double _kPageGapPx = 10;

/// قد إيه من الورقة بياخده المحتوى في صفحة كاملة (بعد الفوتر والمسافة).
/// التصدير بيستخدمه عشان يعرف الجدول محتاج صفحة لوحده ولا لأ.
double quotePdfPageCapacity({
  required int widthPx,
  required double footHeightPx,
}) =>
    kQuotePdfContentHeight / (kQuotePdfContentWidth / widthPx) -
    footHeightPx -
    _kPageGapPx;

/// بلوك جوه صورة الوثيقة، بإحداثيات البكسل: من فوق لتحت.
typedef PdfKeepBand = ({double top, double bottom});

/// ترويسة صفحة كمّل فيها جدول البنود: صورتها جاهزة بنفس رسم الورقة،
/// وارتفاعها بالبكسل في صورة الورقة. بتتحسب على سعة صفحات التكملة بس.
typedef PdfContinuationHeader = ({Uint8List png, double heightPx});

/// بيرسم شريحة من الورقة بكسلها (top وheight بالبكسل) ويرجّعها بألوانها
/// المقوّاة. كل نداء بيرسم شريحة واحدة بس، والمستدعي بيتصرف فيها وبعدين
/// بيطلب اللي بعدها — عشان الذاكرة تفضل شريحة واحدة.
typedef QuotePdfBandRenderer = Future<ui.Image> Function(int top, int height);

/// بيبني ملف الـPDF من شرايح الورقة المرسومة.
///
/// الصفحة بتتركب من تلات حتت: الترويسة اللي بتتكرر، بلوكات المحتوى، والفوتر
/// مع رقم الصفحة. الترويسة بتيجي مرة واحدة على أول صفحة بس — الصفحات اللي
/// بعدها مابتعيدهاش، فمساحتها كلها للمحتوى ومافيش ترويسة مكررة على الورق.
/// القطع بين البلوكات بس — مفيش بلوك بيتقطع نصين، ومفيش بلوك بينزل لوحده في
/// صفحة فاضية لو ينفع ياخد اللي قبله معاه.
///
/// [headBottom] و[footTop] إحداثيات بكسل في [src]: نهاية الترويسة وبداية
/// الفوتر. [cuts] بدايات البلوكات بينهم.
Future<Uint8List> quotePdfFromSheet({
  required int widthPx,
  required double totalHeightPx,
  required QuotePdfBandRenderer renderBand,
  required double headBottom,
  required double footTop,
  List<double> cuts = const <double>[],
  Set<double> breakBefore = const <double>{},
  PdfContinuationHeader? itemsContinuation,
  required TextStyle footerStyle,
  required AppLocalizations l10n,
  required AppFormats formats,
}) async {
  final scale = kQuotePdfContentWidth / widthPx;
  // مقاس بكسلات الورقة بالنسبة لعرض محتوى الصفحة — بيظبط حجم النص اللي
  // بيتحط على صورة الفوتر (رقم الصفحة).
  final ratio = widthPx / kQuotePdfContentWidth;
  final totalH = totalHeightPx;
  final footTopPx = math.min(footTop, totalH);
  final headH = headBottom;
  final footH = totalH - footTopPx;

  // حدود البلوكات: الترويسة، بعدين كل بلوك لحد الفوتر.
  final bounds = <double>[headBottom];
  for (final c in cuts) {
    if (c > bounds.last + 1 && c < footTopPx - 1) bounds.add(c);
  }
  bounds.add(footTopPx);

  final blocks = <PdfKeepBand>[
    for (var i = 0; i < bounds.length - 1; i++)
      (top: bounds[i], bottom: bounds[i + 1]),
  ];

  final pageContentPx = kQuotePdfContentHeight / scale;
  // أول صفحة بتشيل الترويسة، والصفحات اللي بعدها بتبقى كلها محتوى.
  final availableFirst = pageContentPx - headH - footH - _kPageGapPx;
  final availableRest = pageContentPx - footH - _kPageGapPx;
  if (availableRest <= 20) throw StateError('page too small');

  final pages = packPdfPages(
    blocks,
    availableFirst,
    rest: availableRest,
    breakBefore: breakBefore,
    breakBeforeCost: itemsContinuation?.heightPx ?? 0,
  );

  final headerPng = await _png(await renderBand(0, headH.ceil()));
  final footerBase = await renderBand(footTopPx.toInt(), footH.ceil());

  final doc = pw.Document();
  final gapPt = _kPageGapPx * scale;
  for (var i = 0; i < pages.length; i++) {
    final pageBlocks = pages[i];
    final images = <pw.Widget>[];
    // الترويسة على أول صفحة بس.
    final withHeader = i == 0;
    var usedPt = (withHeader ? headH * scale : 0.0) + footH * scale;
    // صفحة بتبدأ بجزء من جدول البنود (مش أول جزء) بتاخد ترويسة مكررة:
    // عنوان «البنود — تابع» وعناوين الأعمدة. الصفحة الأولى ما بتاخدهاش.
    final continuesItems = !withHeader &&
        pageBlocks.isNotEmpty &&
        breakBefore.contains(pageBlocks.first.top) &&
        itemsContinuation != null;
    if (continuesItems) {
      final hPt = itemsContinuation.heightPx * scale;
      usedPt += hPt;
      images.add(
        pw.Image(
          pw.MemoryImage(itemsContinuation.png),
          width: kQuotePdfContentWidth,
          height: hPt,
          fit: pw.BoxFit.fill,
        ),
      );
    }
    for (final b in pageBlocks) {
      final png =
          await _png(await renderBand(b.top.toInt(), (b.bottom - b.top).ceil()));
      final hPt = (b.bottom - b.top) * scale;
      usedPt += hPt;
      images.add(
        pw.Image(
          pw.MemoryImage(png),
          width: kQuotePdfContentWidth,
          height: hPt,
          fit: pw.BoxFit.fill,
        ),
      );
    }
    final spacer = math.max(0.0, kQuotePdfContentHeight - usedPt - gapPt);
    final footerPng = await _png(
      await quotePdfFooterWithPage(footerBase, i + 1, pages.length,
          ratio: ratio,
          style: footerStyle,
          label: l10n.docPageOf(
              formats.digits(i + 1), formats.digits(pages.length)),
          isArabic: formats.isArabic),
    );
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(kQuotePdfMarginPt),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (withHeader)
              pw.Image(
                pw.MemoryImage(headerPng),
                width: kQuotePdfContentWidth,
                height: headH * scale,
                fit: pw.BoxFit.fill,
              ),
            ...images,
            pw.SizedBox(height: spacer),
            pw.Image(
              pw.MemoryImage(footerPng),
              width: kQuotePdfContentWidth,
              height: footH * scale,
              fit: pw.BoxFit.fill,
            ),
          ],
        ),
      ),
    );
  }
  return doc.save();
}

/// توزيع البلوكات على الصفحات.
///
/// آخر صفحة ما تبقاش شبه فاضية: لو طلع فيها بلوك واحد بس واللي قبله فيه أكتر
/// من واحد، بننزّل معاه آخر بلوك من اللي قبله — بشرط إن الاتنين يركبوا في
/// ارتفاع الصفحة. من غير الشرط ده الصفحة كانت بتطلع أطول من الورقة والمحتوى
/// بيتقص في الـPDF.
/// [available] ارتفاع أول صفحة (بعد الترويسة والفوتر)، و[rest] ارتفاع أي صفحة
/// بعدها (بعد الفوتر بس). لو [rest] فاضي، كل الصفحات بنفس الارتفاع.
List<List<PdfKeepBand>> packPdfPages(
  List<PdfKeepBand> blocks,
  double available, {
  double? rest,
  Set<double> breakBefore = const <double>{},
  double breakBeforeCost = 0,
}) {
  final pages = <List<PdfKeepBand>>[];
  var current = <PdfKeepBand>[];
  var used = 0.0;
  for (final b in blocks) {
    final h = b.bottom - b.top;
    // سعة الصفحة اللي بنملأها دلوقتي: الأولى فيها الترويسة، واللي بعدها لأ.
    final capacity = pages.isEmpty ? available : (rest ?? available);
    // [breakBefore] بيفرض إن البلوك يبدأ صفحة جديدة (شرايح جدول البنود).
    final startsPage = breakBefore.contains(b.top);
    if (current.isNotEmpty && (used + h > capacity || startsPage)) {
      pages.add(current);
      current = <PdfKeepBand>[];
      // الصفحة الجديدة لو بتبدأ بجزء من جدول البنود، ترويسته المكررة بتتاكل
      // من سعتها هي بس ([breakBeforeCost]) — الصفحة الأولى ما بتخسربش صف.
      used = startsPage ? breakBeforeCost : 0;
    }
    current.add(b);
    used += h;
  }
  if (current.isNotEmpty) pages.add(current);

  // آخر صفحة ما تبقاش شبه فاضية: لو طلع فيها بلوك واحد بس واللي قبله فيه أكتر
  // من واحد، بننزّل معاه آخر بلوك من اللي قبله — بشرط إن الاتنين يركبوا في
  // ارتفاع صفحة الاستكمال.
  // صفحة البنود التابعة ما بتاخدش بلوك من اللي قبلها: ترويستها في أولها
  // والترتيب بيتلخبط لو دخل بلوك قبلها.
  if (pages.length > 1 &&
      pages.last.length == 1 &&
      pages[pages.length - 2].length > 1 &&
      !breakBefore.contains(pages.last.first.top)) {
    final prev = pages[pages.length - 2];
    final moved = prev.last;
    final movedH = moved.bottom - moved.top;
    final lastH = pages.last.first.bottom - pages.last.first.top;
    if (lastH + movedH <= (rest ?? available)) {
      pages.last.insert(0, prev.removeLast());
    }
  }
  return pages;
}

Future<Uint8List> _png(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) throw StateError('band encode failed');
  return data.buffer.asUint8List();
}

/// تقوية ألوان صورة الوثيقة قبل ما تدخل الـPDF.
///
/// الورقة بتترسم بمقاسات شاشة صغيرة وبعدين بتتكبّر على صفحة A4، فالألوان
/// الهادية (البيج والذهبي الفاتح) بتبان باهتة في الملف. تباين وتشبع خفيفين
/// بيسترجعوا العمق من غير ما يغيّروا هوية الألوان. المقاس نفسه ماتغيرش.
///
/// الصورة الأصلية بتتحرر هنا، والراجعة صورة جديدة بنفس الأبعاد — حدود
/// البلوكات (headBottom/footTop/cuts) بتفضل صالحة.
Future<ui.Image> quotePdfBoostColors(ui.Image src) async {
  final data = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) return src;
  final px = data.buffer.asUint8List();
  const contrast = 1.10;
  const saturation = 1.18;
  for (var i = 0; i + 3 < px.length; i += 4) {
    final r = px[i].toDouble();
    final g = px[i + 1].toDouble();
    final b = px[i + 2].toDouble();
    final luma = 0.299 * r + 0.587 * g + 0.114 * b;
    var nr = luma + (r - luma) * saturation;
    var ng = luma + (g - luma) * saturation;
    var nb = luma + (b - luma) * saturation;
    nr = (nr - 127.5) * contrast + 127.5;
    ng = (ng - 127.5) * contrast + 127.5;
    nb = (nb - 127.5) * contrast + 127.5;
    px[i] = nr.round().clamp(0, 255);
    px[i + 1] = ng.round().clamp(0, 255);
    px[i + 2] = nb.round().clamp(0, 255);
  }
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    px,
    src.width,
    src.height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  final boosted = await completer.future;
  src.dispose();
  return boosted;
}

/// رقم الصفحة بيتحط في فوتر كل صفحة بنفس خط المستند.
///
/// (بيترسم على صورة الفوتر بدل ما يتحط نص في الـPDF، عشان ما نحتاجش نحمّل
/// خط عربي جوه الـPDF.)
Future<ui.Image> quotePdfFooterWithPage(
  ui.Image footer,
  int page,
  int total, {
  required double ratio,
  required TextStyle style,
  required String label,
  required bool isArabic,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImage(footer, ui.Offset.zero, ui.Paint());
  final tp = TextPainter(
    text: TextSpan(
      text: label,
      style: style.copyWith(fontSize: style.fontSize! * ratio),
    ),
    textDirection: isArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr,
  )..layout();
  // على اليمين: اللوجو ساكن على الشمال في الفوتر، فالناحية اليمين فاضية.
  tp.paint(
    canvas,
    ui.Offset(footer.width - 20 * ratio - tp.width, (footer.height - tp.height) / 2),
  );
  final picture = recorder.endRecording();
  return picture.toImage(footer.width, footer.height);
}

