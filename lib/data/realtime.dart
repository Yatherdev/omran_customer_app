import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Subscribes to postgres_changes on [table] and calls [onChange] for every
/// event. Returns a dispose callback — call it from State.dispose().
///
/// Usage in a ConsumerStatefulWidget:
/// ```dart
/// late final _unsub = subscribeTable('requests', (_) => ref.invalidate(...));
/// @override void dispose() { _unsub(); super.dispose(); }
/// ```
/// نفس [subscribeTable] بس على قناة واحدة لكل الجداول اللي الشاشة محتاجاها.
///
/// قبل كده كل جدول كان بيفتح قناته، فشاشة بتشترك في ٣ جداول = ٣ قنوات
/// و٣ نداءات على نفس التغيير. القناة الواحدة بمستمع لكل جدول بتفضل نفس
/// مصادر الأحداث بالظبط، بس الاشتراك واحد.
/// العميل اللي الاشتراكات بتفتح عليه.
///
/// التطبيق بياخده من Supabase.instance، والتست بيستبدله بـnull فمفيش قناة
/// بتتفتح ولا مؤقّت بيفضل شغال بعد ما الشاشة تقفل.
final realtimeClientProvider = Provider<SupabaseClient?>(
  (ref) => Supabase.instance.client,
);

void Function() subscribeTables(
  SupabaseClient client,
  List<(String, String?, String?)> specs,
  void Function(PostgresChangePayload) onChange,
) {
  if (specs.isEmpty) return () {};
  final channel = client.channel(
    'rt-multi-${DateTime.now().microsecondsSinceEpoch}',
  );
  for (final (table, filterColumn, filterValue) in specs) {
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      filter: (filterColumn != null && filterValue != null)
          ? PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: filterColumn,
              value: filterValue,
            )
          : null,
      callback: onChange,
    );
  }
  channel.subscribe();
  return () => channel.unsubscribe();
}
