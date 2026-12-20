// اختبار تقسيم ورقة عرض السعر على صفحات A4.
//
// القاعدة: البلوك مش بيتقطع بين صفحتين، والصفحة الأخيرة مابتاخدش بلوك من
// اللي قبلها إلا لو الاتنين فعلًا بيركبوا في ارتفاع الصفحة (وإلا المحتوى
// بيتقص في الـPDF).
//
// شغّله بـ: flutter test test/quote/quote_pdf_pages_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/quote_doc/quote_pdf_pages.dart';

List<PdfKeepBand> _bands(List<(double, double)> spans) => <PdfKeepBand>[
      for (final (top, bottom) in spans) (top: top, bottom: bottom),
    ];

double _used(List<PdfKeepBand> page) =>
    page.fold<double>(0, (sum, b) => sum + (b.bottom - b.top));

void main() {
  test('اللي بيركب في صفحة واحدة بيفضل في صفحة واحدة', () {
    final pages =
        packPdfPages(_bands(<(double, double)>[(0, 40), (40, 80)]), 100);
    expect(pages.length, 1);
    expect(pages.first.length, 2);
  });

  test('البلوك اللي مايركبش بينزل صفحة جديدة', () {
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 60), (60, 120), (120, 140)]),
      100,
    );
    expect(pages.length, 2);
    expect(pages.first.length, 1);
    expect(pages.last.length, 2);
    expect(_used(pages.last), lessThanOrEqualTo(100));
  });

  test('آخر صفحة ببلوك واحد بتاخد بلوك من اللي قبلها لو فيه مكان', () {
    // صفحة أولى: ٦٠ + ٣٥ = ٩٥، وآخر بلوك ١١ لوحده، فـ ٣٥ + ١١ = ٤٦ يركب.
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 60), (60, 95), (95, 106)]),
      100,
    );
    expect(pages.length, 2);
    expect(pages.first.length, 1);
    expect(pages.last.length, 2);
    expect(_used(pages.last), lessThanOrEqualTo(100));
  });

  test('لو البلوك مش هيركب مع اللي في آخر صفحة مابننزّلوش', () {
    // آخر بلوك ١٠٠ (الصفحة كلها) واللي قبله ٧٠، فالاتنين مابيركبوش مع بعض.
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 20), (20, 90), (90, 190)]),
      100,
    );
    expect(pages.length, 2);
    expect(pages.first.length, 2);
    expect(pages.last.length, 1);
    expect(_used(pages.last), lessThanOrEqualTo(100));
  });
}
