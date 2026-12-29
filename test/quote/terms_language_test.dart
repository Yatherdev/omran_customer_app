import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/payment_repository.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/quote/quote_document.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('نص الشروط بلغة العميل', () {
    test('من غير إنجليزي: العربي زي ما هو في اللغتين', () {
      final s = PaymentRepository.snapshotFromJson(<String, dynamic>{
        'offer_id': 'o1',
        'terms_ar': 'الشروط بالعربي',
      });
      expect(s.termsFor(isArabic: true), 'الشروط بالعربي');
      expect(s.termsFor(isArabic: false), 'الشروط بالعربي');
    });

    test('الإنجليزي متكتب: الإنجليزي في الإنجليزي والعربي في العربي', () {
      final s = PaymentRepository.snapshotFromJson(<String, dynamic>{
        'offer_id': 'o1',
        'terms_ar': 'الشروط بالعربي',
        'terms_en': 'The terms in English',
      });
      expect(s.termsFor(isArabic: true), 'الشروط بالعربي');
      expect(s.termsFor(isArabic: false), 'The terms in English');
    });

    test('الإنجليزي فاضي: بيرجع للعربي', () {
      final s = PaymentRepository.snapshotFromJson(<String, dynamic>{
        'offer_id': 'o1',
        'terms_ar': 'الشروط بالعربي',
        'terms_en': '   ',
      });
      expect(s.termsFor(isArabic: false), 'الشروط بالعربي');
    });

    test('الاتنين فاضيين: null', () {
      final s = PaymentRepository.snapshotFromJson(
          <String, dynamic>{'offer_id': 'o1'});
      expect(s.termsFor(isArabic: false), isNull);
    });
  });

  group('بنود مستند العرض بلغة العميل', () {
    late AppLocalizations ar;
    late AppLocalizations en;

    setUpAll(() async {
      ar = await AppLocalizations.delegate.load(const Locale('ar'));
      en = await AppLocalizations.delegate.load(const Locale('en'));
    });

    test('الإنجليزي موجود: القايمة الإنجليزية', () {
      final d = QuoteDocumentData.fromApi(<String, dynamic>{
        'terms': <String>['بند'],
        'terms_en': <String>['Clause'],
      }, const <dynamic>[]);
      expect(d.termsFor(en), <String>['Clause']);
      expect(d.termsFor(ar), <String>['بند']);
    });

    test('الإنجليزي مش موجود: العربي زي ما هو', () {
      final d = QuoteDocumentData.fromApi(<String, dynamic>{
        'terms': <String>['بند'],
      }, const <dynamic>[]);
      expect(d.termsFor(en), <String>['بند']);
      expect(d.termsFor(ar), <String>['بند']);
    });
  });
}
