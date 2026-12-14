import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tables published to supabase_realtime that this app cares about.
/// Mirrors the omran_staff tick; requests/quotes/payments/chat/etc. so
/// customer screens refresh the moment staff act.
const _realtimeTables = [
  'requests',
  'quotes',
  'quote_versions',
  'order_payments',
  'payment_proofs',
  'deliveries',
  'conversations',
  'messages',
  'notifications',
  // الحاجات اللي الموظف بيكتبها والعميل لازم يشوفها فورًا
  'order_contracts',
  'order_stages',
  'order_reviews',
  'order_change_requests',
  'complaints',
  'bookings',
];

/// Emits a monotonically increasing counter on every postgres change in
/// [_realtimeTables]. Watching this inside a provider re-runs it on change.
final realtimeDbTickProvider = StreamProvider<int>((ref) {
  final client = Supabase.instance.client;
  final controller = StreamController<int>.broadcast();
  final channels = <RealtimeChannel>[];
  var tick = 0;

  for (final table in _realtimeTables) {
    final channel = client.channel('rt-tick-$table');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) {
            tick++;
            controller.add(tick);
          },
        );
    channel.subscribe();
    channels.add(channel);
  }

  ref.onDispose(() {
    for (final ch in channels) {
      ch.unsubscribe();
    }
    controller.close();
  });

  return controller.stream;
});
