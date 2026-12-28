/// ورقة الطلب (A4) اللي بتطلع PDF من «استلمنا طلبك».
///
/// الشكل: لوجو عمران يمين فوق، ورقم الطلب والتاريخ شمال، وخط رفيع تحتهم،
/// وبعده «طلب تصميم»، والقسم، وجدول المقاسات، والخامات والألوان، والملاحظات،
/// وشبكة صور ٢×٢. الورقة بتطول لوحدها لما المحتوى يزيد.
///
/// مفيش سعر ولا أي رقم فلوس، ومفيش أي أسماء (لا عميل ولا موظف)، ومفيش أي
/// حاجة داخلية — رقم الطلب بس.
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

const double _margin = 42;
const PdfColor _hairline = PdfColor.fromInt(0xFFD8CCBA);
const PdfColor _accent = PdfColor.fromInt(0xFFB08D57);
const PdfColor _muted = PdfColor.fromInt(0xFF8A7A66);
const PdfColor _ink = PdfColor.fromInt(0xFF2B1A12);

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

/// «٣٠٠ سم» — الرقم والوحدة بس، من غير مصدر ولا أقواس.
String _sizeValue(AppFormats f, AppLocalizations l10n, ShareField v0) {
  final v = v0.valueCm;
  if (v == null) return '—';
  final rounded = v.roundToDouble();
  final text = (v - rounded).abs() < 0.01
      ? rounded.toInt().toString()
      : v.toStringAsFixed(1);
  return l10n.orderPdfSizeValue(f.digits(text));
}

/// بيبني الورقة ويرجّع بايتات الـPDF.
///
/// [images] مفتاحها `storage_path` — الصور اللي فشلت في التحميل بتتشال من
/// الورقة من غير ما توقفها.
Future<Uint8List> buildOrderPdf({
  required ShareSheet sheet,
  required Map<String, Uint8List> images,
  required AppLocalizations l10n,
  /// اسم الأوضة أو القسم بالعربي المخزّن ← اللي يتكتب على الورقة.
  String Function(String)? roomName,
  /// تسمية المقاس بالعربي المخزّن ← اللي يتكتب على الورقة.
  String Function(String)? fieldLabel,
  String materials = '',
  DateTime? date,
  Uint8List? logo,
}) async {
  final formats = AppFormats.of(l10n.localeName);
  final roomLabel = roomName ?? (String v) => v;
  final fieldText = fieldLabel ?? (String v) => v;
  final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'));
  final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf'));
  final mark = logo ??
      (await rootBundle.load('assets/brand/omran-lockup-dark@3x.png'))
          .buffer
          .asUint8List();

  final doc = pw.Document();
  final when = date ?? DateTime.now();

  pw.TextStyle t(double size, {bool b = false, PdfColor? color}) =>
      pw.TextStyle(
        font: b ? bold : font,
        fontSize: size,
        color: color ?? _ink,
      );

  pw.Widget hairline() => pw.Container(height: 0.7, color: _hairline);

  pw.Widget label(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Text(text, style: t(9, color: _muted)),
      );

  // القيم اللي جاية من الداتابيز عربي — في الصفحة الإنجليزية لازم تتلفّ في
  // اتجاه RTL عشان الحروف تتوصل صح؛ الصفحة العربية اتجاهها RTL أصلاً فمفيش
  // لف ولا أي تغيير في مخرجاتها.
  pw.Widget valueText(String text, {double size = 11, bool b = false}) {
    final w = pw.Text(text, style: t(size, b: b));
    return formats.isArabic
        ? w
        : pw.Directionality(textDirection: pw.TextDirection.rtl, child: w);
  }

  pw.Widget row(String name, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            valueText(name),
            pw.Text(value, style: t(11, b: true)),
          ],
        ),
      );

  // صفوف المقاسات: كل أوضة ليها مقاساتها، ولو أكتر من أوضة بيتكتب اسمها فوق.
  final sizeRows = <pw.Widget>[];
  for (var i = 0; i < sheet.rooms.length; i++) {
    final room = sheet.rooms[i];
    if (sheet.rooms.length > 1) {
      sizeRows.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 2),
        child: valueText(roomLabel(room.name), size: 12, b: true),
      ));
    }
    if (room.fields.isEmpty) {
      sizeRows.add(row(l10n.orderPdfSizes, '—'));
      continue;
    }
    for (var f = 0; f < room.fields.length; f++) {
      sizeRows.add(
          row(fieldText(room.fields[f].label),
              _sizeValue(formats, l10n, room.fields[f])));
      if (f < room.fields.length - 1) sizeRows.add(hairline());
    }
  }

  final notes = <String>[
    for (final room in sheet.rooms)
      if (room.notes.trim().isNotEmpty) room.notes.trim(),
  ];

  // الصور: صفّين في الصف، بنسبة ١٦:٩ وحواف مدوّرة.
  const double gap = 10;
  final double contentWidth = PdfPageFormat.a4.width - _margin * 2;
  final cellWidth = (contentWidth - gap) / 2;
  final cellHeight = cellWidth * 9 / 16;
  final photos = <pw.Widget>[];
  var added = 0;
  for (final room in sheet.rooms) {
    for (final photo in room.photos) {
      if (added >= maxOrderPdfPhotos) break;
      final bytes = images[photo.storagePath];
      if (bytes == null) continue;
      photos.add(pw.Container(
        width: cellWidth,
        height: cellHeight,
        child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
      ));
      added++;
    }
  }
  final photoGrid = pw.Wrap(
    spacing: gap,
    runSpacing: gap,
    children: photos,
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(_margin),
      textDirection:
          formats.isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (ctx) => <pw.Widget>[
        // الترويسة: رقم الطلب والتاريخ على اليمين، واللوجو على الشمال.
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(l10n.orderPdfRequestLine(sheet.orderNumber),
                    style: t(11, b: true)),
                pw.SizedBox(height: 3),
                pw.Text(_dateFor(formats, when), style: t(9, color: _muted)),
              ],
            ),
            pw.SizedBox(height: 26, child: pw.Image(pw.MemoryImage(mark))),
          ],
        ),
        pw.SizedBox(height: 4),
        hairline(),

        pw.SizedBox(height: 12),
        pw.Container(width: 110, height: 2, color: _accent),
        pw.SizedBox(height: 4),
        pw.Text(l10n.orderPdfTitle, style: t(20, b: true)),
        pw.SizedBox(height: 12),
        hairline(),

        pw.SizedBox(height: 4),
        label(l10n.orderPdfSection),
        valueText(
            sheet.section.isEmpty ? '—' : roomLabel(sheet.section),
            size: 16,
            b: true),
        pw.SizedBox(height: 4),
        hairline(),

        pw.SizedBox(height: 4),
        label(l10n.orderPdfSizes),
        ...sizeRows,
        pw.SizedBox(height: 4),
        hairline(),

        pw.SizedBox(height: 4),
        label(l10n.orderPdfMaterialsSection),
        row(l10n.orderPdfMaterials,
            materials.isEmpty ? l10n.orderPdfNotSet : materials),
        hairline(),

        pw.SizedBox(height: 4),
        label(l10n.orderPdfNotes),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: valueText(notes.isEmpty ? '—' : notes.join(' · ')),
        ),
        pw.SizedBox(height: 4),
        hairline(),

        if (photos.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          label(l10n.orderPdfPhotos),
          pw.SizedBox(height: 4),
          photoGrid,
        ],

        pw.SizedBox(height: 4),
        hairline(),
        pw.SizedBox(height: 4),
        pw.Text(
          l10n.orderPdfFooter,
          style: t(8, color: _muted),
        ),
      ],
    ),
  );

  return doc.save();
}
