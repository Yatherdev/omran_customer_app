import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// عرض محتوى صفحة A4 بعد هوامش ٢٠مم (٥٩٥٫٢٨ − ٢×٥٦٫٧).
const double kQuotePdfContentWidth = 482;

/// ارتفاع محتوى A4 بعد نفس الهوامش.
const double kQuotePdfContentHeight = 728;

/// هامش الصفحة في الـPDF بالـpt (٢٠مم).
const double kQuotePdfMarginPt = 56.7;

/// بلوك جوه صورة الوثيقة، بإحداثيات البكسل: من فوق لتحت.
typedef PdfKeepBand = ({double top, double bottom});

/// بيبني ملف الـPDF من صورة الوثيقة المرسومة.
///
/// الصفحات بتتقطع عند أقرب سطر فاضي قبل حد الصفحة، وما بتتقطعش جوه أي بلوك
/// في [keepTogether]: البلوك اللي مش داخل بينتقل كله للصفحة اللي بعدها.
Future<Uint8List> quotePdfFromSheet(
  ui.Image src, {
  List<PdfKeepBand> keepTogether = const <PdfKeepBand>[],
}) async {
  final bands = await quotePdfBands(src, keepTogether: keepTogether);
  final doc = pw.Document();
  for (final b in bands) {
    final band = await _cutBand(src, b.top.toInt(), (b.bottom - b.top).ceil());
    final png = await band.toByteData(format: ui.ImageByteFormat.png);
    band.dispose();
    if (png == null) throw StateError('band encode failed');
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(kQuotePdfMarginPt),
        build: (_) => pw.Image(
          pw.MemoryImage(png.buffer.asUint8List()),
          width: kQuotePdfContentWidth,
          fit: pw.BoxFit.fitWidth,
          alignment: pw.Alignment.topCenter,
        ),
      ),
    );
  }
  return doc.save();
}

/// شرايط الصفحات، ومنها عدد الصفحات: الوثيقة بتترسم مرة واحدة، فلازم نعرف
/// هتتقسم كام صفحة قبل ما نحط رقم الصفحة في الفوتر.
Future<List<PdfKeepBand>> quotePdfBands(
  ui.Image src, {
  List<PdfKeepBand> keepTogether = const <PdfKeepBand>[],
}) async {
  final scale = kQuotePdfContentWidth / src.width;
  final bandSrcH = kQuotePdfContentHeight / scale;
  final totalH = src.height.toDouble();
  final w = src.width;

  final raw = await src.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (raw == null) throw StateError('sheet decode failed');
  final px = raw.buffer.asUint8List();

  bool blankRow(int row) {
    if (row < 0 || row >= src.height) return false;
    final base = row * w * 4;
    for (var x = 0; x < w; x += 3) {
      final i = base + x * 4;
      if (px[i] < 200 || px[i + 1] < 200 || px[i + 2] < 200) return false;
    }
    return true;
  }

  bool allBlank(double from, double to) {
    // آخر صف في الصورة ممكن يكون حرف مضاد للتعرّج مش محتوى.
    final last = math.min(to.floor(), src.height - 2);
    for (var r = from.ceil(); r < last; r++) {
      if (!blankRow(r)) return false;
    }
    return true;
  }

  bool insideBand(double y) =>
      keepTogether.any((b) => y > b.top + 1 && y < b.bottom - 1);

  /// أقرب سطر فاضي قبل حد الصفحة. بنتحرك لفوق بس: أي قطع بعد الحد بيخلّي
  /// الشريط أطول من الصفحة فيتقطع تاني من غير ما حد ياخد باله.
  double cutFrom(double start) {
    final end = math.min(start + bandSrcH, totalH);
    for (var d = 0; d < 300; d++) {
      final cand = end - d;
      if (cand <= start + 40) break;
      if (cand >= totalH) continue;
      if (insideBand(cand)) continue;
      if (blankRow(cand.round())) return cand;
    }
    // مفيش سطر فاضي: لو الحد بيقطع بلوك محمي، ننقله كله للي بعدها.
    for (final b in keepTogether) {
      if (end > b.top && end < b.bottom && b.top - start > 40) return b.top;
    }
    return end;
  }

  final bands = <PdfKeepBand>[];
  var y = 0.0;
  while (y < totalH) {
    final cut = cutFrom(y);
    bands.add((top: y, bottom: cut));
    // آخر شريط رفيع فاضي بيتضم للصفحة اللي قبله بدل صفحة زيادة.
    if (totalH - cut < 80 && allBlank(cut, totalH)) break;
    y = cut;
  }
  return bands;
}

Future<ui.Image> _cutBand(ui.Image src, int top, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    src,
    ui.Rect.fromLTWH(0, top.toDouble(), src.width.toDouble(), height.toDouble()),
    ui.Rect.fromLTWH(0, 0, src.width.toDouble(), height.toDouble()),
    ui.Paint(),
  );
  final picture = recorder.endRecording();
  return picture.toImage(src.width, height);
}
