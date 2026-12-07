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
void Function() subscribeTable(
  String table,
  void Function(PostgresChangePayload) onChange, {
  String? filterColumn,
  String? filterValue,
}) {
  final client = Supabase.instance.client;
  final channel = client.channel('rt-$table-${DateTime.now().microsecondsSinceEpoch}');
  void cb(PostgresChangePayload p) => onChange(p);
  channel
      .onPostgresChanges(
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
        callback: cb,
      );
  channel.subscribe();
  return () => channel.unsubscribe();
}
