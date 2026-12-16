// أرقام المواعيد اللي بتظهر للعميل، مقروءة من app_config وبس.
//
// الشاشات كانت مكتوب فيها الأرقام بالحرف («٢٤ ساعة عمل»، «٧ أيام»، «٤٨ ساعة»).
// لو المالك غيّر المدة من إعدادات الورشة، النص القديم بيكدب على العميل.
// القيمة الفاضية معناها «مش متظبطة» — والشاشة بتخفي السطر بدل ما تخترع رقم.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config_numbers.dart';
import '../core/error_log.dart';
import 'auth_repository.dart';

class OpsConfig {
  const OpsConfig({
    this.expectedResponseHours,
    this.quoteValidDays,
    this.quoteTurnaroundHours,
  });

  /// expected_response_hours: مدة المراجعة الفنية اللي بيوعد بيها العميل.
  final int? expectedResponseHours;

  /// quote_valid_days: مدة صلاحية عرض السعر.
  final int? quoteValidDays;

  /// quote_turnaround_hours: مدة بدء الإنتاج بعد التعاقد.
  final int? quoteTurnaroundHours;

  static const empty = OpsConfig();

  static const List<String> keys = <String>[
    'expected_response_hours',
    'quote_valid_days',
    'quote_turnaround_hours',
  ];

  /// بناء من صفوف app_config (نفس شكل القراءة من الداتابيز).
  factory OpsConfig.fromRows(List<dynamic> rows) {
    Object? valueOf(String key) {
      for (final row in rows) {
        if (row is Map && row['key'] == key) return row['value'];
      }
      return null;
    }

    return OpsConfig(
      expectedResponseHours: parseConfigCount(valueOf('expected_response_hours')),
      quoteValidDays: parseConfigCount(valueOf('quote_valid_days')),
      quoteTurnaroundHours: parseConfigCount(valueOf('quote_turnaround_hours')),
    );
  }
}

/// قراءة واحدة لكل التطبيق. أي فشل في القراءة = مفيش أرقام، ومفيش رقم مخترع.
final opsConfigProvider = FutureProvider<OpsConfig>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  try {
    final rows = await client
        .from('app_config')
        .select('key, value')
        .inFilter('key', OpsConfig.keys);
    return OpsConfig.fromRows(rows as List);
  } catch (e) {
    logError('ops_config.opsConfigProvider', e);
    return OpsConfig.empty;
  }
});
