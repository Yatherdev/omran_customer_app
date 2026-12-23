// بيانات الإشعارات: القوائم والبروفايدرز المشتركة.
// الشاشة في notifications_screen.dart، والصفوف في notifications_rows.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/account_repository.dart';
import '../../../data/realtime_db_tick.dart';

/// إشعارات المستخدم الحالي (RLS: صفوفه بس).
final myNotificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) async {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(accountRepositoryProvider).fetchNotifications();
});

/// عدد الإشعارات اللي لسه مقروءتش — للجرس.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) async {
  final rows = await ref.watch(myNotificationsProvider.future);
  return rows.where((n) => n['read_at'] == null).length;
});
