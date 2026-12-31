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
  'order_review_note_replies',
  'order_change_requests',
  'order_warranties',
  'complaints',
  'bookings',
];

/// Emits a monotonically increasing counter on every postgres change in
/// [_realtimeTables]. Watching this inside a provider re-runs it on change.
///
/// One channel for all tables (same pattern as the staff app) instead of one
/// channel per table, and a short debounce so a single write that touches
/// several tables (a chat message writes messages + notifications +
/// conversations) refreshes the open screens once instead of three times.
final realtimeDbTickProvider = StreamProvider<int>((ref) {
  final client = Supabase.instance.client;
  final controller = StreamController<int>.broadcast();
  var tick = 0;
  Timer? debounce;

  void bump(PostgresChangePayload _) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      if (!controller.isClosed) controller.add(++tick);
    });
  }

  // اسم القناة بياخد جزء متغيّر: إعادة بناء الـProviderScope بتعمل اشتراك
  // جديد قبل ما القديم يتشال في onDispose، والاسم الثابت كان بيخلي الاتنين
  // على نفس القناة. نفس الطريقة اللي في realtime.dart.
  var channel = client.channel(
    'omran-db-tick-${DateTime.now().microsecondsSinceEpoch}',
  );
  for (final table in _realtimeTables) {
    channel = channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      callback: bump,
    );
  }
  channel.subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    controller.close();
    client.removeChannel(channel);
  });

  return controller.stream;
});
