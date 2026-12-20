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
/// - الصفحات بتتقطع عند أقرب سطر فاضي، وما بتتقطعش جوه أي بلوك في
///   [keepTogether].
/// - [tail] هو بلوك التوقيع والفوتر: بيتشال من نص الوثيقة وبيتحط في آخر
///   صفحة عند حدها السفلي، عشان آخر صفحة ما تطلعش نصها فاضي.
Future<Uint8List> quotePdfFromSheet(
  ui.Image src, {
  List<PdfKeepBand> keepTogether = const <PdfKeepBand>[],
  PdfKeepBand? tail,
}) async {
  final scale = kQuotePdfContentWidth / src.width;
  final bandSrcH = kQuotePdfContentHeight / scale;
  final totalH = src.height.toDouble();
  final bodyEnd = tail == null ? totalH : math.min(tail.top, totalH);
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
  double cutFrom(double start, double want) {
    final end = math.min(start + want, bodyEnd);
    for (var d = 0; d < 300; d++) {
      final cand = end - d;
      if (cand <= start + 40) break;
      if (cand >= bodyEnd) continue;
      if (insideBand(cand)) continue;
      if (blankRow(cand.round())) return cand;
    }
    // مفيش سطر فاضي: لو الحد بيقطع بلوك محمي، ننقله كله للي بعدها.
    for (final b in keepTogether) {
      if (end > b.top && end < b.bottom && b.top - start > 40) return b.top;
    }
    return end;
  }

  // بنجمع شرايط الصفحات الأول، وبعدين نركّبها.
  final bands = <PdfKeepBand>[];
  var y = 0.0;
  while (y < bodyEnd) {
    final cut = cutFrom(y, bandSrcH);
    bands.add((top: y, bottom: cut));
    if (bodyEnd - cut < 80 && allBlank(cut, bodyEnd)) break;
    y = cut;
  }

  final tailPt = tail == null ? 0.0 : (tail.bottom - tail.top) * scale;

  final bodyPngs = <Uint8List>[];
  for (final b in bands) {
    bodyPngs.add(await _pngOf(src, b));
  }
  final tailPng = tail == null ? null : await _pngOf(src, tail);

  final doc = pw.Document();
  final lastBodyPt =
      bands.isEmpty ? 0.0 : (bands.last.bottom - bands.last.top) * scale;
  final tailFits =
      tailPng != null && lastBodyPt + tailPt <= kQuotePdfContentHeight - 1;

  pw.Widget img(Uint8List png) => pw.Image(
        pw.MemoryImage(png),
        width: kQuotePdfContentWidth,
        fit: pw.BoxFit.fitWidth,
        alignment: pw.Alignment.topCenter,
      );

  for (var i = 0; i < bodyPngs.length; i++) {
    final isLast = i == bodyPngs.length - 1;
    // آخر صفحة: التوقيع والفوتر بيتحطوا في صورة واحدة عند حد الصفحة السفلي،
    // بدل ما يفضلوا ملزوقين فوق ويسيبوا نص الصفحة فاضي.
    final png = isLast && tailFits
        ? await _composeLastPage(
            src: src,
            body: bands[i],
            tail: tail!,
            pageHeight: (kQuotePdfContentHeight / scale).floor(),
            // لون الورقة من أول بكسل جوه الهامش.
            bg: ui.Color.fromARGB(
              255,
              px[(2 * w + 2) * 4],
              px[(2 * w + 2) * 4 + 1],
              px[(2 * w + 2) * 4 + 2],
            ),
          )
        : bodyPngs[i];
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(kQuotePdfMarginPt),
        build: (_) => img(png),
      ),
    );
  }
  if (tailPng != null && !tailFits) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(kQuotePdfMarginPt),
        build: (_) => img(tailPng),
      ),
    );
  }
  return doc.save();
}

/// آخر صفحة: جسم الصفحة فوق، والتوقيع والفوتر على الحد السفلي، والفراغ
/// بينهم بلون الورقة نفسه.
Future<Uint8List> _composeLastPage({
  required ui.Image src,
  required PdfKeepBand body,
  required PdfKeepBand tail,
  required int pageHeight,
  required ui.Color bg,
}) async {
  final w = src.width;
  final bodyH = (body.bottom - body.top).ceil();
  final tailH = (tail.bottom - tail.top).ceil();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), pageHeight.toDouble()),
    ui.Paint()..color = bg,
  );
  void draw(PdfKeepBand band, double dstTop, int h) {
    canvas.drawImageRect(
      src,
      ui.Rect.fromLTWH(0, band.top, w.toDouble(), h.toDouble()),
      ui.Rect.fromLTWH(0, dstTop, w.toDouble(), h.toDouble()),
      ui.Paint(),
    );
  }

  draw(body, 0, bodyH);
  draw(tail, (pageHeight - tailH).toDouble(), tailH);
  final image = await recorder.endRecording().toImage(w, pageHeight);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) throw StateError('page encode failed');
  return data.buffer.asUint8List();
}

Future<Uint8List> _pngOf(ui.Image src, PdfKeepBand b) async {
  final band = await _cutBand(src, b.top.toInt(), (b.bottom - b.top).ceil());
  final data = await band.toByteData(format: ui.ImageByteFormat.png);
  band.dispose();
  if (data == null) throw StateError('band encode failed');
  return data.buffer.asUint8List();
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
