// المعرّفات والتواريخ: النص المنطقي اللي بيتطبع، مش شكل الحروف.
//
// رقم لاتيني جوه جملة عربية بيتقلب من غير عزل (LRI/PDI)، فالتست ده بيثبت إن
// كل معرّف خارج معزول، وإن التاريخ ما بيتقسمش على سطرين.
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/formatters.dart';
import 'package:omran/presentation/features/quote_doc/quote_document.dart';

void main() {
  group('المعرّفات معزولة', () {
    const lri = '\u2066';
    const pdi = '\u2069';

    test('رقم العرض', () {
      final s = quoteOfferNoAr('OM-001033-Q1');
      expect(s.startsWith(lri), isTrue, reason: 'مفيش بداية عزل: $s');
      expect(s.endsWith(pdi), isTrue, reason: 'مفيش نهاية عزل: $s');
      expect(s, contains('OM-001033-Q1'));
    });

    test('رقم العرض بصيغة ٢٦/٠٠١ يفضل لاتيني', () {
      final s = quoteOfferNoAr('26/001');
      expect(s.startsWith(lri), isTrue);
      expect(s.endsWith(pdi), isTrue);
      expect(s, contains('26/001'));
    });

    test('مرجع الطلب خام، والعزل وقت العرض', () {
      final raw = orderRef('aeabe8fe-d0a5-42e2-9115-e1851dde1b15');
      // النص اللي بيتشارك ما ياخدش رموز تحكم مخفية.
      expect(raw, 'AEABE8');
      final shown = ltrIsolate(raw);
      expect(shown.startsWith(lri), isTrue);
      expect(shown.endsWith(pdi), isTrue);
    });
  });

  group('التاريخ', () {
    test('صيغة واحدة طويلة', () {
      expect(quoteDateAr(DateTime(2026, 12, 29)), formatDateAr('2026-12-29'));
      expect(quoteDateAr(DateTime(2026, 12, 29)), contains('٢٩'));
      expect(quoteDateAr(DateTime(2026, 12, 29)), contains('ديسمبر'));
    });

    test('ما بيتقسمش على سطرين', () {
      // مسافة عادية جوه التاريخ معناها إنه ممكن يتقطع نصين.
      expect(formatDateAr('2026-12-16'), isNot(contains(' ')));
      expect(formatDateAr('2026-12-16'), contains('\u00A0'));
    });
  });
}
