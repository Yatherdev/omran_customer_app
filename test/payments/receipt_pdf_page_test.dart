// بيبني PDF الإيصال من صورة الورقة A4 ويتأكد إنه صفحة واحدة بمقاس A4.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('PDF الإيصال: صفحة A4 واحدة فيها الورقة', () async {
    final png = File('test/goldens/receipt_a4.png').readAsBytesSync();
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.SizedBox(
          width: PdfPageFormat.a4.width,
          height: PdfPageFormat.a4.height,
          child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
        ),
      ),
    );
    final bytes = await doc.save();
    final out = File('/tmp/receipt_page.pdf')..writeAsBytesSync(bytes);
    expect(out.lengthSync(), greaterThan(10000));
    // صفحة واحدة: عدّاد الصفحات في الـPDF = 1.
    final text = String.fromCharCodes(bytes);
    expect(RegExp(r'/Count 1').hasMatch(text), isTrue);
    stdout.writeln('PDF: ${out.path} (${out.lengthSync()} bytes)');
  });
}
