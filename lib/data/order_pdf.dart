/// ورقة الطلب (A4) اللي بتطلع PDF من «استلمنا طلبك».
///
/// ورقة مستند: ترويسة العلامة ورقم الطلب والتاريخ، وبعدها لكل أوضة المقاسات
/// وكل سؤال من أسئلة الرحلة باختياراته واللي العميل اختاره معلَّم، وحالة
/// المكان، وملاحظاته، وصوره.
///
/// مفيش سعر ولا أي رقم فلوس، ومفيش أي حاجة داخلية — بيانات الطلب بس.
library;

import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/formatters.dart';
import '../l10n/app_localizations.dart';
import 'share_sheet.dart';

/// أقصى عدد صور في الورقة — الورقة بتزيد، بس مش بلا نهاية.
const int maxOrderPdfPhotos = 24;

const double _margin = 38;

/// معامل التباعد العمودي؛ بيصغر لما الطلب يبقى فيه غرف أو اختيارات كتير عشان
/// الورقة الأولى تستوعب كل حاجة من غير ما يتقطع منها شيء.
double _sp = 1.0;
const PdfColor _hairline = PdfColor.fromInt(0xFFE2D7C7);
const PdfColor _accent = PdfColor.fromInt(0xFFB08D57);
const PdfColor _muted = PdfColor.fromInt(0xFF8A7A66);
const PdfColor _ink = PdfColor.fromInt(0xFF2B1A12);
const PdfColor _warm = PdfColor.fromInt(0xFFFBF7F1);
const PdfColor _white = PdfColor.fromInt(0xFFFFFFFF);
const PdfColor _navy = PdfColor.fromInt(0xFF1E2A38);
const PdfColor _green = PdfColor.fromInt(0xFF2E7D32);
const PdfColor _greenSoft = PdfColor.fromInt(0xFFE7F3E8);
const PdfColor _cardCream = PdfColor.fromInt(0xFFFDF8EF);
const PdfColor _frameGold = PdfColor.fromInt(0xFFC9AE7E);

/// أسماء الشهور بالعربي — من غير ما نحتاج تحميل بيانات intl.
const List<String> _months = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String _arDate(DateTime d) =>
    toArabicDigits('${d.day} ${_months[d.month - 1]} ${d.year}');

/// التاريخ بلغة الورقة: العربي زي ما هو، والإنجليزي بشهوره وأرقامه.
String _dateFor(AppFormats f, DateTime d) =>
    f.isArabic ? _arDate(d) : f.date(d.toIso8601String());

// ---- شكل الأسئلة على الورقة ----

/// اختيار واحد من اختيارات سؤال، وهل العميل اختاره.
class PdfSpecOption {
  const PdfSpecOption({required this.label, required this.chosen});

  final String label;
  final bool chosen;
}

/// سطر في الورقة: يا إما «اسم ← قيمة»، يا إما «سؤال ← اختياراته».
class PdfSpecItem {
  const PdfSpecItem.value({required this.label, required this.value})
      : options = const <PdfSpecOption>[],
        multi = false;

  const PdfSpecItem.options({
    required this.label,
    required this.options,
    this.multi = false,
  }) : value = '';

  final String label;
  final String value;
  final List<PdfSpecOption> options;
  final bool multi;
}

/// قسم في الورقة: عنوان، وسطور.
class PdfSpecSection {
  const PdfSpecSection({required this.title, required this.items});

  final String title;
  final List<PdfSpecItem> items;
}

/// اتجاه تنسيق الورقة — بنختبر تلاتة قبل ما نعتمد واحد.
enum OrderPdfDirection {
  /// جدول مسطّر كلاسيكي: اسم في عمود، والقيمة أو الاختيارات جنبه.
  ruled,

  /// فورم: خانات محددة، كل سؤال في خانة واختياراته تحت بعض.
  form,

  /// خريطة: شريط رحلة فوق، وكل سؤال فرع على خط رئيسي.
  map,

  /// ورقة المرجع: إطار مزخرف، كروت للمقاسات والأسئلة، شريط صور تحت.
  reference,
}

/// أوضة على الورقة: اسمها اللي بيتكتب، وأقسامها.
class PdfRoomSpec {
  const PdfRoomSpec({required this.title, required this.sections});

  final String title;
  final List<PdfSpecSection> sections;
}

/// بيبني الورقة ويرجّع بايتات الـPDF.
///
/// [images] مفتاحها `storage_path` — الصور اللي فشلت في التحميل بتتشال من
/// الورقة من غير ما توقفها.
///
/// [specs] أقسام كل أوضة بالترتيب، محسوبة في طبقة العرض من نفس أسئلة
/// الرحلة. لو مش موجودة، الورقة بترجع للمقاسات والملاحظات بس.
Future<Uint8List> buildOrderPdf({
  required ShareSheet sheet,
  required Map<String, Uint8List> images,
  required AppLocalizations l10n,
  List<PdfRoomSpec>? specs,
  /// أسئلة الطلب كله (الأولويات والميزانية) — بتتكتب بعد الأوض.
  PdfRoomSpec? project,
  OrderPdfDirection direction = OrderPdfDirection.ruled,
  /// لما الطلب فيه أكتر من أوضة: الورقة الأولى للأوضة الأولى والطلب كله،
  /// وكل أوضة زيادة بتاخد ورقة لوحدها. الافتراضي: كل حاجة على ورقة واحدة.
  bool roomPages = false,
  /// ورقة الصور بالعرض (أفقي): الصورة بتاخد أكبر مساحة ممكنة من غير قص،
  /// وورقة الإجابات تفضل طول. الافتراضي أفقي.
  bool photoLandscape = true,
  String customerName = '',
  String materials = '',
  DateTime? date,
  Uint8List? logo,
}) async {
  final formats = AppFormats.of(l10n.localeName);
  final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'));
  final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf'));
  final mark = logo ??
      (await rootBundle.load('assets/brand/omran-lockup-dark@3x.png'))
          .buffer
          .asUint8List();

  final when = date ?? DateTime.now();
  final doc = pw.Document(
    title: l10n.orderPdfRequestLine(sheet.orderNumber),
    author: 'Omran',
    creator: 'Omran',
    producer: 'Omran',
  );

  final arabicLetters = RegExp(r'[\u0600-\u06FF]');

  pw.TextStyle t(double size,
          {bool b = false, PdfColor? color, double spacing = 0}) =>
      pw.TextStyle(
        font: b ? bold : font,
        fontSize: size,
        color: color ?? _ink,
        lineSpacing: 1.5,
        letterSpacing: spacing,
      );

  /// النص العربي بيتكتب باتجاهه هو، مش باتجاه الصفحة: من غير كده الحروف
  /// بتطلع معكوسة في الورقة الإنجليزية.
  pw.Widget text(String value,
      {double size = 10, bool b = false, PdfColor? color, double spacing = 0}) {
    return pw.Text(
      value,
      style: t(size, b: b, color: color, spacing: spacing),
      textDirection: formats.isArabic || !arabicLetters.hasMatch(value)
          ? null
          : pw.TextDirection.rtl,
    );
  }

  /// رقم الصفحة: اتجاهه LTR مخصوص. في العربي الأرقام العربي-هندية بتتقلب مع
  /// الشرطة لو الاتجاه RTL، فـ«١ / ٢» تطلع «٢ / ١». علامات العزل (U+2066)
  /// مالهاش جليف في خط الورقة، فبنحدد اتجاه النص نفسه بدلها.
  pw.Widget pageCounter(int page, int total,
          {double size = 6.5, bool b = false}) =>
      pw.Text(
        '${formats.digits(page)} / ${formats.digits(total)}',
        style: t(size, b: b, color: _muted),
        textDirection: pw.TextDirection.ltr,
      );

  /// كابشن الصورة مقسوم على الرقم: «صورة» + مسافة + «١». النص الكامل جاي من
  /// الترجمة، وبنفصل عنده بس، عشان أي لغة تحط الرقم في مكانه.
  pw.Widget photoCaption(int index) {
    final n = formats.digits(index);
    final full = l10n.orderPdfPhotoNo(n);
    final at = full.indexOf(n);
    final head = at < 0 ? full : full.substring(0, at).trimRight();
    final tail = at < 0 ? '' : full.substring(at + n.length).trimLeft();
    pw.Widget part(String v) => text(v, size: 8, b: true, color: _accent);
    return pw.Row(
      children: [
        if (head.isNotEmpty) part(head),
        if (head.isNotEmpty) pw.SizedBox(width: 3),
        part(n),
        if (tail.isNotEmpty) pw.SizedBox(width: 3),
        if (tail.isNotEmpty) part(tail),
      ],
    );
  }

  /// علامة ✔ مرسومة — مش حرف في خط ممكن يكون مش موجود.
  pw.Widget tick({PdfColor color = PdfColors.white, double size = 8}) =>
      pw.CustomPaint(
        size: PdfPoint(size, size),
        painter: (canvas, _) {
          canvas
            ..setStrokeColor(color)
            ..setLineWidth(1.5)
            ..moveTo(size * 0.05, size * 0.5)
            ..lineTo(size * 0.36, size * 0.12)
            ..lineTo(size * 0.95, size * 0.9)
            ..strokePath();
        },
      );

  pw.Widget hairline([double width = 0.6]) =>
      pw.Container(height: width, color: _hairline);

  /// اختيار: المختار معبّى بالذهبي وعليه ✔، وغيره محدد برفيع وهادي.
  pw.Widget optionPill(PdfSpecOption o) {
    final chosen = o.chosen;
    return pw.Container(
      margin: const pw.EdgeInsets.only(right: 4, bottom: 4),
      padding: const pw.EdgeInsets.symmetric(horizontal: 5.5, vertical: 3),
      decoration: pw.BoxDecoration(
        color: chosen ? _accent : null,
        border: pw.Border.all(
          color: chosen ? _accent : _hairline,
          width: chosen ? 0.7 : 0.6,
        ),
        borderRadius: pw.BorderRadius.circular(2.5),
      ),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          if (chosen) ...[
            tick(),
            pw.SizedBox(width: 3),
          ],
          text(
            o.label,
            size: 7.5,
            b: chosen,
            color: chosen ? _white : _muted,
          ),
        ],
      ),
    );
  }

  /// عنوان قسم: شريط ذهبي صغير + العنوان.
  pw.Widget sectionTitle(String title) => pw.Padding(
        padding: pw.EdgeInsets.only(top: 18 * _sp, bottom: 3),
        child: pw.Row(
          children: [
            pw.Container(width: 3, height: 10, color: _accent),
            pw.SizedBox(width: 6),
            text(title, size: 9, b: true, spacing: 0.4),
          ],
        ),
      );

  // الصور: كل صورة في صفحة لوحدها، كاملة ومن غير قص، وعلى قد الصفحة.
  final photos = <({Uint8List bytes, String? note})>[];
  for (final room in sheet.rooms) {
    for (final photo in room.photos) {
      if (photos.length >= maxOrderPdfPhotos) break;
      final bytes = images[photo.storagePath];
      if (bytes == null) continue;
      photos.add((bytes: bytes, note: photo.note));
    }
  }

  /// مقاس: الاسم هادي فوق والقيمة قوية تحته.
  pw.Widget sizeCell(PdfSpecItem item) => pw.Padding(
        padding: pw.EdgeInsets.only(bottom: 11 * _sp),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(child: text(item.label, size: 7.5, color: _muted)),
            pw.SizedBox(width: 6),
            text(item.value, size: 9.5, b: true),
          ],
        ),
      );

  pw.Widget choiceCell(PdfSpecItem item) => pw.Padding(
        padding: pw.EdgeInsets.only(bottom: 13 * _sp),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            text(item.label, size: 7.5, color: _muted),
            pw.SizedBox(height: 2),
            if (item.options.isNotEmpty)
              pw.Wrap(
                spacing: 3,
                runSpacing: 3,
                children: [
                  for (final o in item.options) optionPill(o),
                  if (!item.options.any((o) => o.chosen))
                    text(l10n.orderPdfNotAnswered, size: 8, color: _muted),
                ],
              )
            else
              text(item.value, size: 9.5, b: true),
          ],
        ),
      );

  // ---- جسم الورقة: كل حاجة في صفحة واحدة ----
  // أقسام كل أوضة مرة واحدة، وبعدها الاتجاه بيحدد الشكل.
  final specList = specs ?? const <PdfRoomSpec>[];

  /// لما الطلب يبقى فيه أكتر من أوضة، كل أوضة بتتكتب مختصرة: السؤال واللي
  /// اختاره بس، واللي ما اتجاوبش بيتكتب «من غير إجابة». كده كل الأوض بتفضل
  /// على ورقة واحدة زي ما العميل طلب.
  PdfSpecItem compact(PdfSpecItem item) {
    if (item.options.isEmpty) {
      return item.value.trim().isEmpty || item.value == '—'
          ? PdfSpecItem.value(
              label: item.label, value: l10n.orderPdfNotAnswered)
          : item;
    }
    final chosen = <PdfSpecOption>[
      for (final o in item.options)
        if (o.chosen) o,
    ];
    if (chosen.isEmpty) {
      return PdfSpecItem.value(
          label: item.label, value: l10n.orderPdfNotAnswered);
    }
    return PdfSpecItem.options(
        label: item.label, options: chosen, multi: item.multi);
  }

  final compactRooms = specList.length > 1;
  final rawRooms = <({String title, List<PdfSpecSection> sections, ShareRoom room})>[];
  for (var i = 0; i < sheet.rooms.length; i++) {
    final room = sheet.rooms[i];
    final spec = specs != null && i < specs.length ? specs[i] : null;
    rawRooms.add((
      title: spec?.title ?? room.name,
      sections: spec?.sections ??
          <PdfSpecSection>[
            PdfSpecSection(
              title: l10n.orderPdfSizes,
              items: <PdfSpecItem>[
                for (final f in room.fields)
                  PdfSpecItem.value(
                    label: f.label,
                    value: l10n.orderPdfSizeValue(formats.measure(f.valueCm)),
                  ),
              ],
            ),
          ],
      room: room,
    ));
  }

  final roomData = compactRooms
      ? <({String title, List<PdfSpecSection> sections, ShareRoom room})>[
          for (final d in rawRooms)
            (
              title: d.title,
              sections: <PdfSpecSection>[
                for (final sec in d.sections)
                  PdfSpecSection(
                    title: sec.title,
                    items: <PdfSpecItem>[
                      for (final item in sec.items) compact(item),
                    ],
                  ),
              ],
              room: d.room,
            ),
        ]
      : rawRooms;
  final projectData = project;

  /// عنوان الأوضة: رقم في مربع ذهبي + الاسم.
  pw.Widget roomHeader(int i, String title) => pw.Row(
        children: [
          pw.Container(
            width: 15,
            height: 15,
            alignment: pw.Alignment.center,
            color: _accent,
            child: text(formats.digits(i + 1),
                size: 8, b: true, color: _white),
          ),
          pw.SizedBox(width: 6),
          pw.Expanded(child: text(title, size: 13, b: true)),
        ],
      );

  /// ملاحظات الأوضة.
  pw.Widget notesBox(ShareRoom room) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(top: 3),
        padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 5),
        decoration: pw.BoxDecoration(
          color: _warm,
          border: pw.Border(
            left: const pw.BorderSide(color: _accent, width: 2),
            top: pw.BorderSide(color: _hairline, width: 0.6),
            bottom: pw.BorderSide(color: _hairline, width: 0.6),
            right: pw.BorderSide(color: _hairline, width: 0.6),
          ),
        ),
        child: text(room.notes.trim(), size: 8.5),
      );

  /// خانة سؤال في اتجاه الفورم: رأس صغير، وتحته الاختيارات سطر ورا سطر.
  pw.Widget formBox(PdfSpecItem item, {bool sizes = false}) => pw.Container(
        padding: pw.EdgeInsets.all(9 * _sp),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _hairline, width: 0.6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            text(item.label, size: 7.5, b: true, color: _muted),
            pw.SizedBox(height: 4),
            if (item.options.isEmpty)
              text(item.value, size: 10, b: true)
            else if (!item.options.any((o) => o.chosen))
              text(l10n.orderPdfNotAnswered, size: 8, color: _muted)
            else
              for (final o in item.options)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (o.chosen)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 1.5),
                          child: tick(color: _accent, size: 7),
                        )
                      else
                        pw.SizedBox(width: 7),
                      pw.SizedBox(width: 3),
                      pw.Expanded(
                        child: text(
                          o.label,
                          size: o.chosen ? 8.5 : 7.5,
                          b: o.chosen,
                          color: o.chosen ? _ink : _muted,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      );

  /// فرع في اتجاه الخريطة: نقطة على الخط الرئيسي، وعنوان السؤال، واختياراته
  /// على سطر واحد واللي اتقال معلَّم.
  pw.Widget mapBranch(PdfSpecItem item, {bool last = false}) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 14,
            child: pw.Column(
              children: [
                pw.SizedBox(height: 3),
                pw.Container(
                  width: 5,
                  height: 5,
                  decoration: pw.BoxDecoration(
                    color: item.options.any((o) => o.chosen) ? _accent : _hairline,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                ),
                if (!last) pw.Container(width: 0.8, height: 24 * _sp, color: _hairline),
              ],
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Expanded(
            child: pw.Padding(
              padding: pw.EdgeInsets.only(bottom: 11 * _sp),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  text(item.label, size: 8, b: true),
                  pw.SizedBox(height: 2),
                  pw.Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      for (final o in item.options)
                        pw.Row(
                          mainAxisSize: pw.MainAxisSize.min,
                          children: [
                            if (o.chosen) ...[
                              tick(color: _accent, size: 7),
                              pw.SizedBox(width: 2),
                            ],
                            text(
                              o.label,
                              size: 7.5,
                              b: o.chosen,
                              color: o.chosen ? _ink : _muted,
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (item.options.isEmpty)
                    text(item.value, size: 9.5, b: true)
                  else if (!item.options.any((o) => o.chosen))
                    text(l10n.orderPdfNotAnswered, size: 7.5, color: _muted),
                ],
              ),
            ),
          ),
        ],
      );

  final itemCount = specList.fold<int>(
    0,
    (a, r) => a + r.sections.fold<int>(0, (b, s) => b + s.items.length),
  );
  final projectItems = (project?.sections ?? const <PdfSpecSection>[])
      .fold<int>(0, (a, s) => a + s.items.length);
  final weight = itemCount + projectItems + specList.length * 4;
  _sp = weight <= 10
      ? 1.0
      : weight <= 14
          ? 0.86
          : weight <= 20
              ? 0.7
              : weight <= 30
                  ? 0.55
                  : 0.42;

  List<pw.Widget> buildBodyFor(
    List<({String title, List<PdfSpecSection> sections, ShareRoom room})> rooms,
    PdfRoomSpec? proj, {
    int startIndex = 0,
  }) {
  final body = <pw.Widget>[];

  if (direction == OrderPdfDirection.ruled) {
    for (var i = 0; i < rooms.length; i++) {
      final d = rooms[i];
      body.add(pw.SizedBox(height: 18 * _sp));
      body.add(roomHeader(startIndex + i, d.title));
      for (final section in d.sections) {
        body.add(sectionTitle(section.title));
        final sizes = section.title == l10n.orderPdfSizes;
        if (sizes) {
          for (var k = 0; k < section.items.length; k += 2) {
            body.add(pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: sizeCell(section.items[k])),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: k + 1 < section.items.length
                      ? sizeCell(section.items[k + 1])
                      : pw.SizedBox(),
                ),
              ],
            ));
          }
        } else {
          for (var k = 0; k < section.items.length; k += 2) {
            body.add(pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: choiceCell(section.items[k])),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: k + 1 < section.items.length
                      ? choiceCell(section.items[k + 1])
                      : pw.SizedBox(),
                ),
              ],
            ));
          }
        }
      }
      if (d.room.notes.trim().isNotEmpty) {
        body.add(sectionTitle(l10n.orderPdfNotes));
        body.add(notesBox(d.room));
      }
    }
    if (proj != null) {
      body.add(pw.SizedBox(height: 18 * _sp));
      body.add(roomHeader(rooms.length, proj.title));
      for (final section in proj.sections) {
        for (var k = 0; k < section.items.length; k += 2) {
          body.add(pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: choiceCell(section.items[k])),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: k + 1 < section.items.length
                    ? choiceCell(section.items[k + 1])
                    : pw.SizedBox(),
              ),
            ],
          ));
        }
      }
    }
  } else if (direction == OrderPdfDirection.form) {
    for (var i = 0; i < rooms.length; i++) {
      final d = rooms[i];
      body.add(pw.SizedBox(height: 14 * _sp));
      body.add(roomHeader(startIndex + i, d.title));
      body.add(pw.SizedBox(height: 5 * _sp));
      final cells = <PdfSpecItem>[
        for (final section in d.sections)
          for (final item in section.items) item,
      ];
      // تلات خانات في الصف — كل خانة سؤال، والخانات متساوية.
      for (var k = 0; k < cells.length; k += 3) {
        body.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) pw.SizedBox(width: 4),
                pw.Expanded(
                  child: k + c < cells.length
                      ? formBox(cells[k + c])
                      : pw.Container(),
                ),
              ],
            ],
          ),
        ));
      }
      if (d.room.notes.trim().isNotEmpty) {
        body.add(sectionTitle(l10n.orderPdfNotes));
        body.add(notesBox(d.room));
      }
    }
    if (proj != null) {
      body.add(pw.SizedBox(height: 14 * _sp));
      body.add(roomHeader(rooms.length, proj.title));
      final cells = <PdfSpecItem>[
        for (final section in proj.sections)
          for (final item in section.items) item,
      ];
      for (var k = 0; k < cells.length; k += 3) {
        body.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) pw.SizedBox(width: 4),
                pw.Expanded(
                  child: k + c < cells.length
                      ? formBox(cells[k + c])
                      : pw.Container(),
                ),
              ],
            ],
          ),
        ));
      }
    }
  } else {
    // خريطة: شريط رحلة فيه كل خطوة، وبعده فروع الأسئلة على خط رئيسي.
    for (var i = 0; i < rooms.length; i++) {
      final d = rooms[i];
      body.add(pw.SizedBox(height: 14));
      body.add(roomHeader(startIndex + i, d.title));
      body.add(pw.SizedBox(height: 6 * _sp));
      final allItems = <PdfSpecItem>[
        for (final section in d.sections)
          for (final item in section.items) item,
      ];
      final answered =
          allItems.where((i) => i.options.any((o) => o.chosen)).length;
      body.add(pw.Padding(
        padding: pw.EdgeInsets.only(bottom: 16 * _sp),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            text('$answered / ${allItems.length}', size: 7.5, b: true, color: _accent),
            pw.SizedBox(height: 3),
            pw.Row(
              children: [
                for (var k = 0; k < allItems.length; k++)
                  pw.Expanded(
                    child: pw.Container(
                      margin: const pw.EdgeInsets.only(right: 2),
                      height: 3,
                      color: k < answered ? _accent : _warm,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ));
      for (var k = 0; k < allItems.length; k += 2) {
        body.add(pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: mapBranch(allItems[k], last: k >= allItems.length - 1)),
            pw.SizedBox(width: 16),
            pw.Expanded(
              child: k + 1 < allItems.length
                  ? mapBranch(allItems[k + 1], last: k + 1 >= allItems.length - 1)
                  : pw.SizedBox(),
            ),
          ],
        ));
      }
      if (d.room.notes.trim().isNotEmpty) {
        body.add(sectionTitle(l10n.orderPdfNotes));
        body.add(notesBox(d.room));
      }
    }
    if (proj != null) {
      body.add(pw.SizedBox(height: 18 * _sp));
      body.add(roomHeader(rooms.length, proj.title));
      final allItems = <PdfSpecItem>[
        for (final section in proj.sections)
          for (final item in section.items) item,
      ];
      for (var k = 0; k < allItems.length; k += 2) {
        body.add(pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: mapBranch(allItems[k], last: k >= allItems.length - 1)),
            pw.SizedBox(width: 16),
            pw.Expanded(
              child: k + 1 < allItems.length
                  ? mapBranch(allItems[k + 1], last: k + 1 >= allItems.length - 1)
                  : pw.SizedBox(),
            ),
          ],
        ));
      }
    }
  }

    return body;
  }

  final bodyPages = roomPages && roomData.length > 1
      ? <List<pw.Widget>>[
          buildBodyFor(<({String title, List<PdfSpecSection> sections, ShareRoom room})>[
            roomData.first,
          ], projectData),
          for (var i = 1; i < roomData.length; i++)
            buildBodyFor(<({String title, List<PdfSpecSection> sections, ShareRoom room})>[
              roomData[i],
            ], null, startIndex: i),
        ]
      : <List<pw.Widget>>[buildBodyFor(roomData, projectData)];

  final totalPages = (direction == OrderPdfDirection.reference
          ? (roomPages && roomData.length > 1 ? roomData.length : 1)
          : bodyPages.length) +
      photos.length;

  pw.Widget footerRow(int page) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 6),
        padding: const pw.EdgeInsets.only(top: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _hairline, width: 0.6)),
        ),
        // رقم الصفحة على اليمين في كل الصفحات وفي اللغتين، زي صفحة المرجع،
        // عشان ما ينطش من ناحية لناحية بين صفحة وصفحة.
        child: pw.Row(
          children: [
            if (formats.isArabic) ...[
              pageCounter(page, totalPages),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: text(l10n.orderPdfFooter, size: 6.5, color: _muted),
              ),
            ] else ...[
              pw.Expanded(
                child: text(l10n.orderPdfFooter, size: 6.5, color: _muted),
              ),
              pw.SizedBox(width: 10),
              pageCounter(page, totalPages),
            ],
          ],
        ),
      );

  // ---- صفحة أولى: كل الأسئلة والإجابات والملاحظات ----

  // ---- ورقة المرجع: إطار، كروت، شرائح، شريط صور ----
  final rtl = formats.isArabic;
  // في الـpdf الاتجاه بيقلب start/end، فـ«start» معناها يمين في العربي
  // وشمال في الإنجليزي. اللي كان مكتوب قبل كده (end في العربي) كان بيحط
  // العناوين وكروت الأسئلة على الشمال.
  const crossStart = pw.CrossAxisAlignment.start;

  pw.Widget refIcon(String kind) => pw.SizedBox(
        width: 20,
        height: 20,
        child: pw.CustomPaint(
          size: const PdfPoint(20, 20),
          painter: (canvas, _) {
            canvas
              ..setStrokeColor(_frameGold)
              ..setLineWidth(0.9);
            if (kind == 'height') {
              canvas
                ..moveTo(10, 3)
                ..lineTo(10, 17)
                ..moveTo(7.5, 5.5)
                ..lineTo(10, 3)
                ..lineTo(12.5, 5.5)
                ..moveTo(7.5, 14.5)
                ..lineTo(10, 17)
                ..lineTo(12.5, 14.5);
            } else {
              canvas
                ..drawRect(3, 6, 14, 8)
                ..moveTo(6, 6)
                ..lineTo(9, 14)
                ..moveTo(10, 6)
                ..lineTo(13, 14)
                ..moveTo(3, 18)
                ..lineTo(17, 18)
                ..moveTo(5, 16.5)
                ..lineTo(3, 18)
                ..lineTo(5, 19.5)
                ..moveTo(15, 16.5)
                ..lineTo(17, 18)
                ..lineTo(15, 19.5);
            }
            canvas.strokePath();
          },
        ),
      );

  pw.Widget refPencil() => pw.SizedBox(
        width: 12,
        height: 12,
        child: pw.CustomPaint(
          size: const PdfPoint(12, 12),
          painter: (canvas, _) {
            canvas
              ..setStrokeColor(_accent)
              ..setLineWidth(0.9)
              ..moveTo(2, 10)
              ..lineTo(9.5, 2.5)
              ..lineTo(11, 4)
              ..lineTo(3.5, 11.5)
              ..lineTo(2, 11.5)
              ..closePath()
              ..strokePath();
          },
        ),
      );

  const double refContentWidth = 515;

  // مقياس المسافات: كل فراغ في الورقة من الأرقام دي، مفيش رقم بيتكتب مرة
  // تانية في مكان تاني. نفس الشبكة بين الكروت، بين الصفوف، بين الأقسام،
  // وجوه الكارت وجوه الشريحة.
  const double gapCard = 8; // بين كرتين جنب بعض
  var gapRow = 4.0; // بين صف كروت والصف اللي بعده
  var gapHeading = 3.0; // بين عنوان القسم والبلوك بتاعه
  var gapBlock = 5.0; // بين بلوك والبلوك اللي بعده
  const double padCardH = 9; // جوه الكارت أفقي
  const double padCardV = 6; // جوه الكارت رأسي
  const double gapPill = 4; // بين الشرائح
  const double cardRadius = 9;

  pw.Widget refPill(PdfSpecOption o) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: pw.BoxDecoration(
          color: o.chosen ? _navy : _white,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(
              color: o.chosen ? _navy : _hairline, width: 0.7),
        ),
        child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            if (o.chosen) ...[
              tick(color: _white, size: 6),
              pw.SizedBox(width: 2),
            ],
            text(o.label,
                size: 7.5, b: o.chosen, color: o.chosen ? _white : _muted),
          ],
        ),
      );

  pw.Widget refQuestionCard(PdfSpecItem item) => pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(
            padCardH, padCardV, padCardH, padCardV),
        decoration: pw.BoxDecoration(
          color: _cardCream,
          borderRadius: pw.BorderRadius.circular(cardRadius),
          border: pw.Border.all(color: _hairline, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: crossStart,
          children: [
            text(item.label, size: 7.5, b: true, color: _ink),
            pw.SizedBox(height: 3),
            if (item.options.isEmpty)
              text(item.value, size: 9, b: true, color: _ink)
            else ...[
              // Wrap في الـpdf مابيقلبش ترتيب الشرائح في العربي، فبنعكسها
              // بإيدينا عشان أول اختيار يبقى على اليمين.
              pw.Wrap(
                spacing: gapPill,
                runSpacing: gapPill,
                children: [
                  for (final o in rtl ? item.options.reversed : item.options)
                    refPill(o),
                ],
              ),
              // «من غير إجابة» سطر لوحده تحت الاختيارات في كل كارت، مش
              // بيلزق في آخر صف. كده كل كارت مش متجاوب شكله زي التاني،
              // ومفيش كارت بيتغير شكله لما الاختيارات تاخد سطرين.
              if (!item.options.any((o) => o.chosen)) ...[
                pw.SizedBox(height: gapPill + 1),
                text(l10n.orderPdfNotAnswered, size: 7.5, color: _muted),
              ],
            ],
          ],
        ),
      );



  // وضع مضغوط لما المقاسات تبقى ٥ أو أكتر: نفس الشكل بمسافات أقل
  // عشان شريط الصور يفضل على نفس الورقة.
  var measureHeight = 52.0;
  var headerHeight = 104.0;

  // صف كروت بارتفاع واحد: الجدول بيساوي ارتفاع الخلايا في الصف، فالكروت
  // بتبقى مستوية مع بعض مهما اختلف طول الكلام جواها.
  pw.Widget refCardRow(List<PdfSpecItem> items) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: gapRow),
      child: items.length > 1
          ? pw.Table(
              defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(1),
                1: pw.FlexColumnWidth(1),
              },
              children: [
                // الجدول مابيقلبش ترتيب خلاياه في العربي، فبنقلبها بإيدينا:
                // أول كارت في الصف لازم يبقى على اليمين.
                pw.TableRow(children: [
                  pw.Padding(
                    padding: pw.EdgeInsets.only(right: gapCard),
                    child: refQuestionCard(rtl ? items[1] : items[0]),
                  ),
                  refQuestionCard(rtl ? items[0] : items[1]),
                ]),
              ],
            )
          // كارت لوحده بياخد عرض البلوك كله، مفيش خانة فاضية جنبه.
          : refQuestionCard(items[0]),
    );
  }

  pw.Widget refMeasureCard(PdfSpecItem item, String kind) {
    final raw = item.value.trim();
    final cut = raw.lastIndexOf(' ');
    final number = cut > 0 ? raw.substring(0, cut) : raw;
    final unit = cut > 0 ? raw.substring(cut + 1) : '';
    final textLeft = rtl ? 0.0 : 26.0;
    final iconLeft = rtl ? null : 0.0;
    final iconRight = rtl ? 0.0 : null;
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(10, 5, 10, 5),
      decoration: pw.BoxDecoration(
        color: _cardCream,
        borderRadius: pw.BorderRadius.circular(9),
        border: pw.Border.all(color: _hairline, width: 0.8),
      ),
      child: pw.Stack(
        children: [
          pw.Positioned(
            left: iconLeft,
            right: iconRight,
            top: 7,
            child: refIcon(kind),
          ),
          pw.Positioned(
            left: textLeft,
            right: rtl ? 26.0 : null,
            top: 2,
            child: text(item.label, size: 7.5, color: _muted),
          ),
          pw.Positioned(
            left: textLeft,
            right: rtl ? 26.0 : null,
            top: 12,
            child: text(
              unit.isEmpty ? number : '$number $unit',
              size: 16,
              b: true,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }


  pw.Widget refSectionTitle(String title) => pw.Padding(
        padding: pw.EdgeInsets.only(top: gapBlock, bottom: gapHeading),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.start,
          children: [text(title, size: 10, b: true, color: _ink)],
        ),
      );

  pw.Widget refNotes(ShareRoom room) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.fromLTRB(
            padCardH, padCardV, padCardH, padCardV),
        decoration: pw.BoxDecoration(
          color: _cardCream,
          borderRadius: pw.BorderRadius.circular(cardRadius),
          border: pw.Border.all(color: _hairline, width: 0.8),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          // القلم عند بداية السطر: يمين في العربي، شمال في الإنجليزي.
          children: [
            refPencil(),
            pw.SizedBox(width: 6),
            pw.Expanded(child: text(room.notes.trim(), size: 8.5)),
          ],
        ),
      );

  pw.Page referencePage({
    required List<({String title, List<PdfSpecSection> sections, ShareRoom room})>
        rooms,
    required PdfRoomSpec? proj,
    required int pageNo,
    required int pages,
  }) {
    final first = rooms.first.room;
    final placeItem = <PdfSpecItem>[
      for (final r in rooms)
        for (final sec in r.sections)
          for (final i in sec.items)
            if (i.label == l10n.stepPlace) i,
    ].firstOrNull;
    final placeLabel = placeItem == null
        ? first.placeReady
        : (placeItem.options.where((o) => o.chosen).map((o) => o.label).firstOrNull ??
            l10n.orderPdfNotAnswered);

    if (rtl) {
      gapBlock = 3;
      gapRow = 2;
      measureHeight = 54;
    }

    final body = <pw.Widget>[
      // شريط واحد: العلامة على طرف، وكتلة العنوان على الطرف التاني.
      // Stack مش Row: صف الـRow بيتعكس في RTL فالاتنين كانوا بيقربوا من نفس
      // الطرف. هنا كل واحد متثبّت على طرفه بالنقاط.
      pw.SizedBox(
        height: headerHeight,
        child: pw.Stack(
          children: [
            pw.Positioned(
              left: rtl ? 0 : null,
              right: rtl ? null : 0,
              top: 2,
              child: pw.SizedBox(
                  height: 20, child: pw.Image(pw.MemoryImage(mark))),
            ),
            pw.Positioned(
              left: rtl ? null : 0,
              right: rtl ? 0 : null,
              top: 0,
              child: pw.Column(
                crossAxisAlignment: rtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  text(l10n.orderPdfTitle, size: 24, b: true, color: _ink),
                  pw.SizedBox(height: 3),
                  text(
                    '${l10n.orderPdfRequestLine(sheet.orderNumber)} · ${_dateFor(formats, when)}',
                    size: 9,
                    color: _muted,
                  ),
                  pw.SizedBox(height: 8),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: _greenSoft,
                      borderRadius: pw.BorderRadius.circular(12),
                    ),
                    child: pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        pw.Container(
                          width: 9,
                          height: 9,
                          decoration: pw.BoxDecoration(
                              color: _green, shape: pw.BoxShape.circle),
                          child:
                              pw.Center(child: tick(color: _white, size: 5.5)),
                        ),
                        pw.SizedBox(width: 4),
                        text(placeLabel, size: 8, b: true, color: _green),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      pw.SizedBox(height: 7),
      pw.Container(height: 1.2, color: _frameGold),
    ];

    // صفحة عربي: مسافات أضيق.

    // بلوكات الورقة بالترتيب، وكل بلوك بيخلص قبل اللي بعده:
    // المقاسات، ثم الأسئلة، ثم الطلب كله، ثم الملاحظات. الصور ليها صفحة
    // لوحدها بعد كده، مش على صفحة الإجابات.
    // الأوض اللي مالهاش أي حاجة تتعرض بتتشال من الصفحة خالص، عشان ما ينفعش
    // يطلع عنوان أوضة وتحته ولا سطر (الطلب عادة أوضة واحدة، وده احتياط
    // لو وصل طلب بأكتر من أوضة).
    final printable = <({String title, List<PdfSpecSection> sections, ShareRoom room})>[
      for (final r in rooms)
        if (r.sections.any((sec) => sec.items.isNotEmpty) ||
            r.room.notes.trim().isNotEmpty ||
            r.room.hasAnswers)
          r,
    ];

    for (final r in printable) {
      final sizes = <PdfSpecItem>[
        for (final sec in r.sections)
          if (sec.title == l10n.orderPdfSizes) ...sec.items,
      ];
      if (sizes.isEmpty) continue;
      if (printable.length > 1) body.add(refSectionTitle(r.title));
      body.add(refSectionTitle(l10n.orderPdfSizes));
      // صفوف متوازنة: كل الكروت بنفس العرض والفراغات متساوية، ولو الكروت
      // كتير بتتقسم على صفوف متساوية من غير كارت لوحده في آخر صف.
      const contentWidth = refContentWidth;
      const minCard = 118.0;
      final maxPerRow = (contentWidth / minCard).floor().clamp(2, 4);
      final rowsCount = (sizes.length / maxPerRow).ceil();
      final perRow = (sizes.length / rowsCount).ceil();
      for (var start = 0; start < sizes.length; start += perRow) {
        final rowItems = sizes.sublist(
          start,
          (start + perRow) > sizes.length ? sizes.length : start + perRow,
        );
        final cardWidth =
            (contentWidth - gapCard * (rowItems.length - 1)) / rowItems.length;
        body.add(pw.Padding(
          padding: pw.EdgeInsets.only(bottom: gapRow),
          child: pw.Row(
            children: [
              for (var k = 0; k < rowItems.length; k++) ...[
                if (k > 0) pw.SizedBox(width: gapCard),
                pw.SizedBox(
                  width: cardWidth,
                  height: measureHeight,
                  child: refMeasureCard(
                      rowItems[k], (start + k).isEven ? 'wall' : 'height'),
                ),
              ],
            ],
          ),
        ));
      }
    }

    for (final r in printable) {
      final choices = <PdfSpecItem>[
        for (final sec in r.sections)
          if (sec.title != l10n.orderPdfSizes) ...sec.items,
      ];
      if (choices.isEmpty) continue;
      if (printable.length > 1) body.add(refSectionTitle(r.title));
      body.add(refSectionTitle(l10n.orderPdfChoices));
      for (var k = 0; k < choices.length; k += 2) {
        body.add(refCardRow(<PdfSpecItem>[
          choices[k],
          if (k + 1 < choices.length) choices[k + 1],
        ]));
      }
    }

    if (proj != null) {
      final items = <PdfSpecItem>[
        for (final sec in proj.sections)
          for (final i in sec.items) i,
      ];
      body.add(refSectionTitle(proj.title));
      for (var k = 0; k < items.length; k += 2) {
        body.add(refCardRow(<PdfSpecItem>[
          items[k],
          if (k + 1 < items.length) items[k + 1],
        ]));
      }
    }

    // الملاحظات آخر بلوك، وصندوقها بيمدّ لآخر خط في الصفحة: مفيش فراغ
    // ميت تحت آخر بلوك. الصندوق بيفضل بنفس الشكل لو الملاحظة فاضية.
    final noteRooms = printable.isEmpty ? rooms : printable;
    for (var i = 0; i < noteRooms.length; i++) {
      if (noteRooms.length > 1) body.add(refSectionTitle(noteRooms[i].title));
      body.add(refSectionTitle(l10n.orderPdfNotes));
      final box = refNotes(noteRooms[i].room);
      body.add(i == noteRooms.length - 1 ? pw.Expanded(child: box) : box);
    }

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (ctx) => pw.Stack(
        fit: pw.StackFit.expand,
        children: [
          pw.Container(color: _warm),
          pw.Positioned(
            left: 22,
            top: 22,
            right: 22,
            bottom: 22,
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _frameGold, width: 0.9),
                borderRadius: pw.BorderRadius.circular(3),
              ),
            ),
          ),
          pw.Positioned(
            left: 16,
            top: 16,
            child: pw.Container(
              width: 13,
              height: 13,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  left: pw.BorderSide(color: _frameGold, width: 0.9),
                  top: pw.BorderSide(color: _frameGold, width: 0.9),
                ),
              ),
            ),
          ),
          pw.Positioned(
            right: 16,
            top: 16,
            child: pw.Container(
              width: 13,
              height: 13,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  right: pw.BorderSide(color: _frameGold, width: 0.9),
                  top: pw.BorderSide(color: _frameGold, width: 0.9),
                ),
              ),
            ),
          ),
          pw.Positioned(
            left: 16,
            bottom: 16,
            child: pw.Container(
              width: 13,
              height: 13,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  left: pw.BorderSide(color: _frameGold, width: 0.9),
                  bottom: pw.BorderSide(color: _frameGold, width: 0.9),
                ),
              ),
            ),
          ),
          pw.Positioned(
            right: 16,
            bottom: 16,
            child: pw.Container(
              width: 13,
              height: 13,
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  right: pw.BorderSide(color: _frameGold, width: 0.9),
                  bottom: pw.BorderSide(color: _frameGold, width: 0.9),
                ),
              ),
            ),
          ),
          pw.Positioned(
            left: 40,
            top: 40,
            right: 40,
            bottom: 60,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [...body],
            ),
          ),
          pw.Positioned(
            left: 40,
            right: 40,
            bottom: 38,
            child: pw.Container(
              padding: const pw.EdgeInsets.only(top: 4),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                    top: pw.BorderSide(color: _hairline, width: 0.6)),
              ),
              child: pw.Row(
                children: [
                  if (rtl) ...[
                    pageCounter(pageNo, pages, size: 7.5, b: true),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: text(l10n.orderPdfFooter, size: 7, color: _muted),
                    ),
                  ] else ...[
                    pw.Expanded(
                      child: text(l10n.orderPdfFooter, size: 7, color: _muted),
                    ),
                    pw.SizedBox(width: 10),
                    pageCounter(pageNo, pages, size: 7.5, b: true),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  if (direction == OrderPdfDirection.reference) {
    final refGroups =
        <List<({String title, List<PdfSpecSection> sections, ShareRoom room})>>[
      roomPages && roomData.length > 1
          ? <({String title, List<PdfSpecSection> sections, ShareRoom room})>[
              roomData.first,
            ]
          : roomData,
      if (roomPages && roomData.length > 1)
        for (var i = 1; i < roomData.length; i++)
          <({String title, List<PdfSpecSection> sections, ShareRoom room})>[
            roomData[i],
          ],
    ];
    final refTotal = refGroups.length + photos.length;
    for (var g = 0; g < refGroups.length; g++) {
      doc.addPage(referencePage(
        rooms: refGroups[g],
        proj: g == 0 ? projectData : null,
        pageNo: g + 1,
        pages: refTotal,
      ));
    }
  } else {
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(_margin, _margin, _margin, 26),
      textDirection:
          formats.isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // الترويسة: اللوجو على جنب، والعنوان ورقم الطلب والتاريخ على التاني.
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(height: 24, child: pw.Image(pw.MemoryImage(mark))),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    text(l10n.orderPdfTitle, size: 16, b: true),
                    pw.SizedBox(height: 2),
                    text(l10n.orderPdfRequestLine(sheet.orderNumber),
                        size: 8.5, b: true, color: _accent),
                    pw.SizedBox(height: 1),
                    text(_dateFor(formats, when), size: 7.5, color: _muted),
                    if (customerName.trim().isNotEmpty)
                      text(customerName.trim(), size: 7.5, color: _muted),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Container(height: 1.6, color: _accent),
          pw.SizedBox(height: 1),
          hairline(0.6),
          ...bodyPages.first,
          pw.Spacer(),
          footerRow(1),
        ],
      ),
    ),
  );

  }

  // ---- الأوض الزيادة: كل أوضة على ورقة لوحدها لما يتطلب الوضع ده ----
  if (direction != OrderPdfDirection.reference) {
  for (var b = 1; b < bodyPages.length; b++) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(_margin, _margin, _margin, 26),
        textDirection:
            formats.isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              children: [
                pw.SizedBox(height: 16, child: pw.Image(pw.MemoryImage(mark))),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: text(l10n.orderPdfRequestLine(sheet.orderNumber),
                      size: 8, b: true, color: _accent),
                ),
              ],
            ),
            pw.SizedBox(height: 5),
            hairline(0.6),
            ...bodyPages[b],
            pw.Spacer(),
            footerRow(b + 1),
          ],
        ),
      ),
    );
  }

  }

  // ---- صفحة لكل صورة: الصورة كاملة، على قد الصفحة، ومن غير قص ----
  // الصورة وكابشنها بلوك واحد بيتملك الصفحة: الكابشن تحت الصورة على طول،
  // والبلوك في نص الصفحة، فالفراغ اللي فاضل متساوي فوق وتحت.
  for (var i = 0; i < photos.length; i++) {
    final photo = photos[i];
    doc.addPage(
      pw.Page(
        pageFormat: photoLandscape
            ? PdfPageFormat.a4.landscape
            : PdfPageFormat.a4,
        // هامش صغير متساوي: الصورة بتاخد أكبر مساحة ممكنة من غير أي قص.
        margin: const pw.EdgeInsets.all(14),
        textDirection:
            formats.isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            // الصورة هي اللي بتاخد المساحة الفاضلة، والكابشن والفوتر مكانهم
            // محجوز تحتها. قبل كده الصورة بكامل عرض الصفحة كانت بتاكل المساحة
            // كلها فالكابشن كان بيتشال من غير ما حد ياخد باله.
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.center,
                child: pw.Image(
                  pw.MemoryImage(photo.bytes),
                  fit: pw.BoxFit.contain,
                ),
              ),
            ),
            pw.SizedBox(height: 7),
            pw.Row(
              children: [
                // المشكّل بيبلع المسافة اللي قبل رقم عربي-هندي فبتطلع «صورة١»،
                // وعلامات الاتجاه مالهاش جليف في خط الورقة. فبنقسم الكابشن:
                // الكلمة، مسافة محجوزة، الرقم — في اتجاه الصفحة نفسه.
                photoCaption(i + 1),
                if (photo.note != null) ...[
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Container(
                      alignment: pw.Alignment.centerLeft,
                      child: text(photo.note!, size: 8.5),
                    ),
                  ),
                ],
              ],
            ),
            footerRow(totalPages - photos.length + i + 1),
          ],
        ),
      ),
    );
  }

  return _cleanProducer(await doc.save(), 'Omran');
}

/// الـPDF بيحط اسم المكتبة اللي بنته جنب اسم المنتج في بيانات المستند.
/// الورقة دي ورقة العميل، فبنسيب اسم عمران بس: بنستبدل النص اللي بين قوسين
/// بنفس الطول بالظبط (مسافات في الآخر) عشان مواضع الكائنات في الملف تفضل زي
/// ما هي.
Uint8List _cleanProducer(Uint8List bytes, String text) {
  int find(List<int> needle, [int from = 0]) {
    for (var i = from; i <= bytes.length - needle.length; i++) {
      var ok = true;
      for (var k = 0; k < needle.length; k++) {
        if (bytes[i + k] != needle[k]) {
          ok = false;
          break;
        }
      }
      if (ok) return i;
    }
    return -1;
  }

  final marker = '/Producer'.codeUnits;
  final at = find(marker);
  if (at < 0) return bytes;
  final open = find('('.codeUnits, at);
  if (open < 0) return bytes;
  var depth = 0;
  var close = open;
  for (; close < bytes.length; close++) {
    if (bytes[close] == 0x28) {
      depth++;
    } else if (bytes[close] == 0x29) {
      depth--;
      if (depth == 0) break;
    }
  }
  if (close <= open + 1) return bytes;
  final out = Uint8List.fromList(bytes);
  for (var i = open + 1; i < close; i++) {
    final k = i - (open + 1);
    out[i] = k < text.length ? text.codeUnitAt(k) : 0x20;
  }
  return out;
}
