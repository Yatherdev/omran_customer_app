// إشعارات العميل: أحدثها فوق، والضغطة بتعلّم المقروء وتفتح الطلب أو المحادثة.
import 'package:flutter/material.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/account_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';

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

/// id الإشعار bigint — بيرجع رقم أو نص حسب الحجم، فبنطبّعه على int.
int? _notifId(Map<String, dynamic> n) {
  final raw = n['id'];
  if (raw is int) return raw;
  return int.tryParse('$raw');
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen>
    with WidgetsBindingObserver {
  /// محادثة الطلب — بتتعمل لو مش موجودة. null لو فشلت.
  Future<String?> _conversationFor(WidgetRef ref, String requestId) async {
    try {
      return await ref.read(chatRepositoryProvider).openRequestChat(requestId);
    } catch (e) {
      logError('notifications_screen._conversationFor', e);
      return null;
    }
  }

  /// رجوع من الخلفية: الإشعارات محلية، فبنقرا الجدول من جديد.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(myNotificationsProvider);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _markRead(WidgetRef ref, List<int> ids) async {
    if (ids.isEmpty) return;
    try {
      await ref
          .read(accountRepositoryProvider)
          .markNotificationsRead(ids)
          .timeout(const Duration(seconds: 20));
      ref.invalidate(myNotificationsProvider);
    } catch (e) {
      logError('notifications_screen._markRead', e);
      // الشاشة تفضل شغالة حتى لو تعليم المقروء فشل
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(myNotificationsProvider);
    final all = async.valueOrNull ?? const <Map<String, dynamic>>[];
    final unread = all
        .where((n) => n['read_at'] == null)
        .map(_notifId)
        .whereType<int>()
        .toList();
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,
        title: const Text('الإشعارات'),
        actions: [
          if (unread.isNotEmpty)
            TextButton(
              onPressed: () => _markRead(ref, unread),
              child: const Text('تحديد الكل كمقروء'),
            ),
        ],
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الإشعارات',
          onRetry: () => ref.invalidate(myNotificationsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const AppEmptyState(
              title: 'مفيش إشعارات',
              message: 'أول ما يحصل جديد على طلبك هتلاقيه هنا',
            );
          }
          return AppRefresh(
            onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
              myNotificationsProvider,
            ]),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpace.screenPadding),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpace.x2),
              itemBuilder: (_, i) {
                final n = rows[i];
                final payload = (n['payload'] as Map?) ?? const {};
                final isNew = n['read_at'] == null;
                final requestId = payload['request_id'] as String?;
                final convId = payload['conversation_id'] as String?;
                final type = n['type'] as String? ?? '';
                final id = _notifId(n);
                return InkWell(
                  onTap: () async {
                    if (id != null) await _markRead(ref, [id]);
                    if (!context.mounted) return;
                    // إشعار التسليم بيفتح شاشة الاستلام والتقييم والضمان.
                    // إشعار رد على المحادثة بيفتح المحادثة نفسها. الإشعارات
                    // القديمة اللي مفيهاش conversation_id بندوّر على محادثة
                    // الطلب من request_id، بدل ما نفتح الطلب.
                    if (type == 'chat_reply') {
                      final target =
                          convId ??
                          (requestId == null
                              ? null
                              : await _conversationFor(ref, requestId));
                      if (!context.mounted) return;
                      if (target != null) {
                        context.push('/chat/$target');
                        return;
                      }
                      if (requestId != null) {
                        context.push('/request/$requestId');
                      }
                      return;
                    }
                    if (requestId != null && type == 'delivery_recorded') {
                      context.push('/request/$requestId/delivery');
                      return;
                    }
                    // إشعار العرض بيفتح شاشة العرض نفسها، مش الطلب.
                    if (requestId != null && type.startsWith('payment')) {
                      context.push('/request/$requestId/payments');
                      return;
                    }
                    if (requestId != null && type.startsWith('quote')) {
                      context.push('/request/$requestId/quote-ready');
                    } else if (requestId != null) {
                      context.push('/request/$requestId');
                    } else if (convId != null) {
                      context.push('/chat/$convId');
                    }
                  },
                  child: AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsetsDirectional.only(top: 6, start: 8),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isNew
                                ? AppColors.primary
                                : Colors.transparent,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                payload['title_ar'] as String? ??
                                    'تحديث على طلبك',
                                style: AppText.of(context).body.copyWith(color: AppColors.body),
                              ),
                              if ((payload['body_ar'] as String?)?.isNotEmpty ??
                                  false) ...[
                                const SizedBox(height: 4),
                                Text(
                                  payload['body_ar'] as String,
                                  style: AppText.of(
                                    context,
                                  ).caption.copyWith(color: AppColors.ink2),
                                ),
                              ],
                              // امتى: «من ٣ ساعات»، «امبارح»، وبعد أسبوع التاريخ.
                              if (formatSinceAr(n['created_at'] as String?)
                                  case final String since
                                  when since.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  since,
                                  style: AppText.of(
                                    context,
                                  ).caption.copyWith(color: AppColors.muted),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
