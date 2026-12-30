import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/core/workshop_info.dart';
import 'package:omran/presentation/features/journey/contract_document.dart';

/// نص العقد اللي بيتطبع: لازم يطلع بلغة القارئ — الإنجليزي لو الورشة كتبته،
/// وإلا العربي زي ما هو. ده الاختبار اللي بيثبت إن الورقة بتاعة العميل
/// الأجنبي مش هتطلع بعربي.
Map<String, dynamic> _wrapper({bool withEnglish = true}) => <String, dynamic>{
      'order_number': 'ORD-2026-0412',
      'customer_name': 'Yasmin Adel',
      'customer_phone': '01012345678',
      'contract': <String, dynamic>{
        'number': 'CN-2026-0041',
        'issued_at': '2026-12-20T10:00:00Z',
        'signed_at': '2026-12-21T12:00:00Z',
        'signature_name': 'Yasmin Adel',
        'product_line': 'Kitchen',
        'lead_days': 45,
        'delivery_date': '2027-02-05',
        'warranty_months': 24,
        'replacement_days': 14,
        'lines': <Map<String, dynamic>>[
          {'title': 'Base units', 'qty': 6, 'amount': 48000},
        ],
        'terms': '١. نطاق العرض: يشمل البنود المكتوبة فيه فقط.\n'
            '٢. الدفع: ٥٠٪ مقدم عند التعاقد.',
        if (withEnglish)
          'terms_en': '1. Scope: the offer covers the items written in it only.\n'
              '2. Payment: 50% on signing.',
        'total_egp': 62000,
        'deposit_egp': 24800,
        'balance_egp': 37200,
      },
    };

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the English reader gets the English contract clauses', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final data = ContractDocumentData.fromApi(_wrapper(), l10n: en);
    expect(data.clauses, hasLength(2));
    expect(data.clauses.first, 'Scope: the offer covers the items written in it only.');
    expect(data.clauses.last, 'Payment: 50% on signing.');
    for (final c in data.clauses) {
      expect(_arabic.hasMatch(c), isFalse, reason: 'Arabic leaked: $c');
    }
  });

  test('the Arabic reader keeps the Arabic contract clauses', () async {
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    final data = ContractDocumentData.fromApi(_wrapper(), l10n: ar);
    expect(data.clauses, hasLength(2));
    expect(data.clauses.first, contains('نطاق العرض'));
    expect(data.clauses.last, contains('الدفع'));
  });

  test('the printed header follows the reader language too', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    final dEn = ContractDocumentData.fromApi(_wrapper(), l10n: en);
    final dAr = ContractDocumentData.fromApi(_wrapper(), l10n: ar);
    expect(dEn.companyName, WorkshopInfo.nameEn);
    expect(dEn.companyAddress, WorkshopInfo.addressEn);
    expect(_arabic.hasMatch(dEn.companyName), isFalse);
    expect(_arabic.hasMatch(dEn.companyAddress), isFalse);
    expect(dAr.companyName, WorkshopInfo.name);
    expect(dAr.companyAddress, WorkshopInfo.address);
  });

  test('without English text the English reader falls back to the Arabic text',
      () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final data =
        ContractDocumentData.fromApi(_wrapper(withEnglish: false), l10n: en);
    expect(data.clauses, hasLength(2));
    expect(data.clauses.first, contains('نطاق العرض'));
  });
}
