// تفقيط المبالغ بالعربي: رقم المبلغ زي ما هو مكتوب بالحروف في الإيصال.
//
// القاعدة: بنقسّم الرقم لمجموعات تلات أرقام، وكل مجموعة بتتكتب بكلماتها
// وبعدها اسم مرتبتها (ألف/مليون/مليار) بصيغتها الصح (مفرد/مثنى/جمع/تمييز).
import 'formatters.dart';

const List<({String one, String two, String few, String many})> _scales = [
  (one: '', two: '', few: '', many: ''),
  (one: 'ألف', two: 'ألفان', few: 'آلاف', many: 'ألفًا'),
  (one: 'مليون', two: 'مليونان', few: 'ملايين', many: 'مليونًا'),
  (one: 'مليار', two: 'ملياران', few: 'مليارات', many: 'مليارًا'),
];

const List<String> _ones = [
  '',
  'واحد',
  'اثنان',
  'ثلاثة',
  'أربعة',
  'خمسة',
  'ستة',
  'سبعة',
  'ثمانية',
  'تسعة',
];

const List<String> _teens = [
  'عشرة',
  'أحد عشر',
  'اثنا عشر',
  'ثلاثة عشر',
  'أربعة عشر',
  'خمسة عشر',
  'ستة عشر',
  'سبعة عشر',
  'ثمانية عشر',
  'تسعة عشر',
];

const List<String> _tens = [
  '',
  '',
  'عشرون',
  'ثلاثون',
  'أربعون',
  'خمسون',
  'ستون',
  'سبعون',
  'ثمانون',
  'تسعون',
];

const List<String> _hundreds = [
  '',
  'مائة',
  'مئتان',
  'ثلاثمائة',
  'أربعمائة',
  'خمسمائة',
  'ستمائة',
  'سبعمائة',
  'ثمانمائة',
  'تسعمائة',
];

/// كلمات مجموعة واحدة (١ إلى ٩٩٩) من غير اسم المرتبة.
String _threeDigits(int n) {
  final parts = <String>[];
  final h = n ~/ 100;
  final rest = n % 100;
  if (h > 0) parts.add(_hundreds[h]);
  if (rest > 0) {
    if (rest < 10) {
      parts.add(_ones[rest]);
    } else if (rest < 20) {
      parts.add(_teens[rest - 10]);
    } else {
      final u = rest % 10;
      final t = rest ~/ 10;
      parts.add(u == 0 ? _tens[t] : '${_ones[u]} و${_tens[t]}');
    }
  }
  return parts.join(' و');
}

/// اسم المرتبة بصيغته: مفرد (١ أو ١٠٠+)، مثنى (٢)، جمع (٣–١٠)، تمييز (١١–٩٩).
String _scaleWord(int n, int scale) {
  final s = _scales[scale];
  if (n == 1) return s.one;
  if (n == 2) return s.two;
  // الصيغة بتتبع آخر رقمين: ٣–١٠ جمع، ١١–٩٩ تمييز، والباقي مفرد.
  final r = n % 100;
  if (r == 0) return s.one;
  if (r >= 3 && r <= 10) return s.few;
  if (r >= 11) return s.many;
  return s.one;
}

/// صيغة المرتبة لما يجي بعدها اسم العملة مباشرة:
/// «خمسة آلاف جنيه»، «أربعون ألف جنيه»، «مائة ألف جنيه».
String _scaleBeforeCurrency(int n, int scale) {
  final s = _scales[scale];
  if (n == 1) return s.one;
  if (n == 2) return s.two;
  final r = n % 100;
  if (r >= 3 && r <= 10) return s.few;
  return s.one;
}

/// المبلغ بالحروف: «أربعون ألف جنيه مصري لا غير».
String tafqitEgp(num amount) {
  final total = amount.round();
  final egp = total.abs();
  if (egp == 0) return 'صفر جنيه مصري لا غير';

  // تقسيم لمجموعات من تلات أرقام من الآخر.
  final groups = <int>[];
  var rest = egp;
  while (rest > 0) {
    groups.add(rest % 1000);
    rest ~/= 1000;
  }

  // لو آخر مجموعة (الجنيهات) صفر، اسم العملة بيلزق بآخر مرتبة من غير واو،
  // والمرتبة بتبقى مفردة: «أربعون ألف جنيه مصري» مش «أربعون ألفًا وجنيه مصري».
  final hasUnits = groups.isNotEmpty && groups[0] != 0;
  // أقل مرتبة فيها رقم — اسم العملة بيلزق بيها هي.
  var lastScale = 0;
  for (var i = 0; i < groups.length; i++) {
    if (groups[i] != 0) {
      lastScale = i;
      break;
    }
  }
  final words = <String>[];
  for (var i = groups.length - 1; i >= 0; i--) {
    final n = groups[i];
    if (n == 0) continue;
    if (i == 0) {
      words.add(_currencyWords(n));
      continue;
    }
    final withCurrency = !hasUnits && i == lastScale;
    final scaleWord = withCurrency ? _scaleBeforeCurrency(n, i) : _scaleWord(n, i);
    final tail = withCurrency ? ' جنيه مصري' : '';
    if (n == 1 || n == 2) {
      words.add('$scaleWord$tail');
    } else {
      words.add('${_threeDigits(n)} $scaleWord$tail');
    }
  }
  return '${words.join(' و')} لا غير';
}

/// الجنيه نفسه في آخر مجموعة: مفرد/مثنى/جمع/تمييز.
String _currencyWords(int n) {
  if (n == 1) return 'جنيه مصري واحد';
  if (n == 2) return 'جنيهان مصريان';
  if (n <= 10) return '${_threeDigits(n)} جنيهات مصرية';
  if (n < 100) return '${_threeDigits(n)} جنيهًا مصريًا';
  return '${_threeDigits(n)} جنيه مصري';
}

/// المبلغ اللي بيتكتب في الإيصال: الرقم بالفاصلة العادية وتحته الحروف.
String receiptAmountLine(num amount) => formatEgp(amount);

/// نص التفقيط مع كلمة «جنيه مصري» لو الرقم كله أصفار مرتبة أعلى من الجنيه.
String tafqitReceipt(num amount) => tafqitEgp(amount);
