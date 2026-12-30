// اختبار تقسيم ورقة عرض السعر على صفحات A4.
//
// القاعدة: البلوك مش بيتقطع بين صفحتين، والصفحة الأخيرة مابتاخدش بلوك من
// اللي قبلها إلا لو الاتنين فعلًا بيركبوا في ارتفاع الصفحة (وإلا المحتوى
// بيتقص في الـPDF).
//
// شغّله بـ: flutter test test/quote/quote_pdf_pages_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/presentation/features/quote/quote_pdf_pages.dart';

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

  test('الترويسة المكررة بتتحسب على سعة صفحة التابعة بس', () {
    // صفحة ١: بيانات (٣٠) + أول جزء من البنود (٦٠) = ٩٠، فاضل ١٠.
    // صفحة ٢ بتبدأ بباقي البنود، وترويستها ٢٠ بتتاكل من سعتها هي:
    // ٢٠ + ٦٠ + ٢٥ = ١٠٥ > ١٠٠، فالإجماليات بتنزل صفحة لوحدها.
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 30), (30, 90), (90, 150), (150, 175)]),
      100,
      rest: 100,
      breakBefore: <double>{90},
      breakBeforeCost: 20,
    );
    expect(pages.length, 3);
    expect(pages[0].length, 2);
    expect(pages[1].single.top, 90);
    expect(pages[2].single.top, 150);
  });

  test('الترويسة ما بتنقصش من سعة الصفحة الأولى', () {
    // نفس البلوكات من غير ترويسة: الإجماليات بتركب في صفحة التابعة.
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 30), (30, 90), (90, 150), (150, 175)]),
      100,
      rest: 100,
      breakBefore: <double>{90},
    );
    expect(pages.length, 2);
    expect(pages[0].length, 2);
    expect(pages[1].length, 2);
  });

  test('صفحة البنود التابعة ما بتاخدش بلوك من اللي قبلها', () {
    // آخر صفحة فيها بلوك واحد (جزء من البنود) واللي قبلها فيه اتنين؛
    // القاعدة القديمة كانت هتنزّل بلوك معاها، والترويسة كانت هتبقى فوقه.
    final pages = packPdfPages(
      _bands(<(double, double)>[(0, 40), (40, 70), (70, 90)]),
      100,
      rest: 100,
      breakBefore: <double>{70},
      breakBeforeCost: 20,
    );
    expect(pages.length, 2);
    expect(pages[0].length, 2);
    expect(pages[1].single.top, 70);
  });
}
