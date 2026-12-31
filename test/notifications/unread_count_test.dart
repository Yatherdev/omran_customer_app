// عدد الجرس: رقم واحد من عدّ في السيرفر، من غير ما ينزّل صفوف.
//
// الحالات اللي لازم تتغطى: صفر، وفيه غير مقروء، وبعد تعليم واحد كمقروء.
// وكمان: الجرس مابيلمسش `fetchNotifications` خالص — ده اللي كان بينزّل
// آخر ١٠٠ إشعار مع كل تحديث.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/account_repository.dart';
import 'package:omran/data/realtime_db_tick.dart';
import 'package:omran/presentation/features/notifications/notifications_data.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// مستودع وهمي: بيعدّ من غير أي شبكة، وبيصرخ لو حد طلب الصفوف.
class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository(this.unread)
      : super(SupabaseClient('https://example.supabase.co', 'anon'));

  final List<int> unread;
  int countCalls = 0;
  int fetchCalls = 0;

  @override
  Future<int> countUnreadNotifications() async {
    countCalls++;
    return unread.length;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    fetchCalls++;
    throw StateError('الجرس ماينزّلش صفوف');
  }

  @override
  Future<void> markNotificationsRead(List<int> ids) async {
    unread.removeWhere(ids.contains);
  }
}

void main() {
  Future<int> readBell(
    _FakeAccountRepository repo, {
    StreamController<int>? ticks,
  }) async {
    final controller = ticks ?? StreamController<int>.broadcast();
    final container = ProviderContainer(
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(repo),
        realtimeTickProvider(DbTickKind.notifications).overrideWith((ref) => controller.stream),
      ],
    );
    addTearDown(container.dispose);
    if (ticks == null) addTearDown(controller.close);
    return container.read(unreadNotificationsProvider.future);
  }

  test('صفر غير مقروء = صفر على الجرس', () async {
    final repo = _FakeAccountRepository(<int>[]);
    expect(await readBell(repo), 0);
    expect(repo.fetchCalls, 0);
  });

  test('فيه غير مقروء = العدد الصح', () async {
    final repo = _FakeAccountRepository(<int>[1, 2, 3]);
    expect(await readBell(repo), 3);
    expect(repo.fetchCalls, 0);
  });

  test('بعد تعليم واحد كمقروء الرقم بينزل، والتحديث الحي بيوصله', () async {
    final repo = _FakeAccountRepository(<int>[10, 11]);
    final ticks = StreamController<int>.broadcast();
    final container = ProviderContainer(
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(repo),
        realtimeTickProvider(DbTickKind.notifications).overrideWith((ref) => ticks.stream),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(ticks.close);

    // بنسجّل مستمع عشان الحالة تفضل عايشة بين القراءتين.
    final seen = <int>[];
    final sub = container.listen<AsyncValue<int>>(
      unreadNotificationsProvider,
      (_, next) {
        final v = next.valueOrNull;
        if (v != null) seen.add(v);
      },
      fireImmediately: true,
    );
    addTearDown(sub.close);

    await Future<void>.delayed(Duration.zero);
    expect(await container.read(unreadNotificationsProvider.future), 2);

    await repo.markNotificationsRead(<int>[10]);
    ticks.add(1);
    await Future<void>.delayed(Duration.zero);
    expect(await container.read(unreadNotificationsProvider.future), 1);
    expect(seen, contains(1));
    expect(repo.fetchCalls, 0, reason: 'ولا مرة نزّل صفوف عشان الجرس');
  });
}
