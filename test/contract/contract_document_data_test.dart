import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/l10n/app_localizations.dart';
import 'package:omran/presentation/features/journey/contract_document.dart';

/// الورقة بتقرا رد `get_order_contract` زي ما هو: مفيش رقم بيتحسب هنا،
/// واللي مش في البيانات بيطلع «—» مش صفر.
void main() {
  late AppLocalizations ar;
  late AppLocalizations en;

  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Map<String, dynamic> wrapper({String terms = ''}) => <String, dynamic>{
        'order_number': 'OM-001175',
        'customer_name': 'أحمد',
        'customer_phone': '01507116315',
        'contract': <String, dynamic>{
          'id': 'c1',
          'number': 'CT-OM-001175',
          'issued_at': '2026-12-23T18:59:31Z',
          'signed_at': '2026-12-23T18:59:31Z',
          'signature_name': 'أحمد',
          'product_line': 'مطبخ + رخام',
          'lead_days': 35,
          'delivery_date': '2027-01-27',
          'warranty_text': 'سنتان',
          'replacement_days': 14,
          'total_egp': 72500,
          'deposit_egp': 29000,
          'balance_egp': 43500,
          'terms': terms,
          'lines': <dynamic>[
            {'title': 'مطبخ', 'qty': 5.0, 'amount': 47500.0},
          ],
          'payments': <dynamic>[
            {
              'kind': 'deposit',
              'percent': 40,
              'amount_egp': 29000.0,
              'state': 'due',
              'due_now': true,
            },
            {
              'kind': 'delivery',
              'percent': 30,
              'amount_egp': 21750.0,
              'state': 'paid',
              'due_now': false,
            },
          ],
        },
        'contracts': <dynamic>[
          {
            'id': 'c1',
            'number': 'CT-OM-001175',
            'total_egp': 72500,
            'signed_at': null,
          },
        ],
      };

  test('الأرقام بتوصل زي ما هي من الرد', () {
    final d = ContractDocumentData.fromApi(wrapper(), l10n: ar, companyName: 'عمران');
    expect(d.number, 'CT-OM-001175');
    expect(d.total, 72500);
    expect(d.deposit, 29000);
    expect(d.balance, 43500);
    expect(d.lines.single.title, 'مطبخ');
    expect(d.lines.single.amount, 47500);
    expect(d.instalments.length, 2);
    expect(d.instalments.first.percent, 40);
    expect(d.instalments.first.state, ar.stateDue);
    expect(d.instalments.last.state, ar.statePaid);
    expect(d.signed, isTrue);
    expect(d.warranty, 'سنتان');
  });

  test('بالإنجليزي: حالات الدفعات وأسماء الدفعات بتتترجم', () {
    final d = ContractDocumentData.fromApi(wrapper(), l10n: en);
    expect(d.instalments.first.state, en.stateDue);
    expect(d.instalments.last.state, en.statePaid);
    expect(d.instalments.first.title, 'First payment');
  });

  test('البنود المرقّمة في القاعدة مابتترقّمش مرتين', () {
    final d = ContractDocumentData.fromApi(
      wrapper(
          terms: '١. نطاق العرض: البنود المكتوبة فقط.\n٢. الصلاحية: سبعة أيام.',
        ),
      l10n: ar,
    );
    expect(d.clauses, [
      'نطاق العرض: البنود المكتوبة فقط.',
      'الصلاحية: سبعة أيام.',
    ]);
  });

  test('بند واحد طويل بيفضل بند واحد — مفيش قص', () {
    final long = 'أ' * 400;
    final d = ContractDocumentData.fromApi(wrapper(terms: long), l10n: ar);
    expect(d.clauses.single, long);
  });

  test('الطلب اللي فيه أكتر من عقد: مفيش عقد واحد يتعرض', () {
    final w = wrapper();
    w['contract'] = null;
    w['multiple'] = true;
    final d = ContractDocumentData.fromApi(w, l10n: ar, companyName: 'عمران');
    expect(d.total, 0);
    expect(d.number, '');
    expect(d.clauses, isEmpty);
  });
}
