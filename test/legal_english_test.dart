import 'package:flutter_test/flutter_test.dart';
import 'package:omran/core/legal/legal_content.dart';
import 'package:omran/core/legal/legal_doc.dart';
import 'package:omran/core/legal/legal_localized.dart';
import 'package:omran/core/legal/legal_replacement_warranty.dart';

/// النص القانوني الإنجليزي: مفيش حرف عربي فيه، ونفس عدد الأقسام والسطور
/// بتاع العربي، فمفيش قسم ساقط في الترجمة.
bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

void main() {
  group('privacy doc', () {
    test('English has no Arabic and matches the Arabic structure', () {
      expect(_hasArabic(kPrivacyDocEn.title), isFalse);
      expect(_hasArabic(kPrivacyDocEn.kicker), isFalse);
      expect(_hasArabic(kPrivacyDocEn.updatedLabel), isFalse);
      expect(_hasArabic(kPrivacyDocEn.versionLabel), isFalse);
      expect(kPrivacyDocEn.sections.length, kPrivacyDoc.sections.length);
      expect(kPrivacyDocEn.summary.length, kPrivacyDoc.summary.length);
      expect(kPrivacyDocEn.intro.length, kPrivacyDoc.intro.length);
      for (var i = 0; i < kPrivacyDoc.sections.length; i++) {
        final ar = kPrivacyDoc.sections[i];
        final en = kPrivacyDocEn.sections[i];
        expect(_hasArabic(en.title), isFalse, reason: 'section $i title');
        expect(en.lines.length, ar.lines.length, reason: 'section $i lines');
        expect(en.note == null, ar.note == null, reason: 'section $i note');
        for (final line in en.lines) {
          expect(_hasArabic(line), isFalse, reason: 'section $i line');
        }
      }
    });
  });

  group('terms doc', () {
    test('English has no Arabic and matches the Arabic structure', () {
      expect(_hasArabic(kTermsDocEn.title), isFalse);
      expect(kTermsDocEn.sections.length, kTermsDoc.sections.length);
      expect(kTermsDocEn.summary.length, kTermsDoc.summary.length);
      for (var i = 0; i < kTermsDoc.sections.length; i++) {
        final ar = kTermsDoc.sections[i];
        final en = kTermsDocEn.sections[i];
        expect(_hasArabic(en.title), isFalse, reason: 'section $i title');
        expect(en.lines.length, ar.lines.length, reason: 'section $i lines');
        expect(en.note == null, ar.note == null, reason: 'section $i note');
        for (final line in en.lines) {
          expect(_hasArabic(line), isFalse, reason: 'section $i line');
        }
      }
    });
  });

  group('replacement warranty doc', () {
    test('English has no Arabic and matches the Arabic structure', () {
      expect(legalReplacementWarrantyDocEn.sections.length,
          legalReplacementWarrantyDoc.sections.length);
      expect(legalReplacementWarrantyDocEn.intro.length,
          legalReplacementWarrantyDoc.intro.length);
      for (var i = 0; i < legalReplacementWarrantyDoc.sections.length; i++) {
        final ar = legalReplacementWarrantyDoc.sections[i];
        final en = legalReplacementWarrantyDocEn.sections[i];
        expect(_hasArabic(en.title), isFalse, reason: 'section $i title');
        expect(en.lines.length, ar.lines.length, reason: 'section $i lines');
        for (final line in en.lines) {
          expect(_hasArabic(line), isFalse, reason: 'section $i line');
        }
      }
      expect(_hasArabic(kLegalLastUpdatedEn), isFalse);
      expect(legalContactSectionEn.lines.length, legalContactSection.lines.length);
    });
  });

  group('selection by language', () {
    test('English locale picks the English documents', () {
      expect(privacyDocFor('en'), same(kPrivacyDocEn));
      expect(termsDocFor('en'), same(kTermsDocEn));
      expect(replacementWarrantyDocFor('en'),
          same(legalReplacementWarrantyDocEn));
      expect(legalLastUpdatedFor('en'), kLegalLastUpdatedEn);
    });

    test('Arabic locale picks the Arabic documents unchanged', () {
      expect(privacyDocFor('ar'), same(kPrivacyDoc));
      expect(termsDocFor('ar'), same(kTermsDoc));
      expect(replacementWarrantyDocFor('ar'), same(legalReplacementWarrantyDoc));
      expect(legalLastUpdatedFor('ar'), kLegalLastUpdated);
    });
  });
}
