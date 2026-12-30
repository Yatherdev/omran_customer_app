// إشعارات العميل: مجمّعة تحت عناوين أيام («النهارده»، «إمبارح»، وبعدها
// التاريخ)، كل صف بأيقونة نوعه على اليمين، عنوان بولد، سطر ثانوي، والوقت
// على الشمال. الضغطة بتعلّم المقروء وتفتح الطلب أو المحادثة زي ما كانت.
import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/account_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_feedback.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';

import 'notifications_data.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_failure.dart';

export 'notifications_data.dart';

part 'notifications_rows.dart';

/// id الإشعار bigint — بيرجع رقم أو نص حسب الحجم، فبنطبّعه على int.
int? _notifId(Map<String, dynamic> n) {
  final raw = n['id'];
  if (raw is int) return raw;
  return int.tryParse('$raw');
}

/// عنوان اليوم اللي الإشعار بيتحته: «النهارده»، «إمبارح»، وبعد كده التاريخ.
String _dayLabel(BuildContext context, String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final l10n = AppLocalizations.of(context);
  if (diff <= 0) return l10n.today;
  if (diff == 1) return l10n.yesterday;
  if (Localizations.localeOf(context).languageCode == 'ar') {
    return formatDateAr(iso);
  }
  return MaterialLocalizations.of(context).formatMediumDate(d);
}

/// وقت الصف: «دلوقتي» و«من ٥ دقايق» للساعة الأخيرة، وبعدها الساعة نفسها
/// («١٠:٣٠ ص») لأن عنوان اليوم فوقه بيقول اليوم. مفيش «من ٠ ساعات» ولا
/// تكرار «امبارح / امبارح».
String _whenLabel(BuildContext context, String? iso) {
  final then = DateTime.tryParse(iso ?? '')?.toLocal();
  if (then == null) return '';
  final diff = DateTime.now().difference(then);
  final l10n = AppLocalizations.of(context);
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  // الوقت اللي في المستقبل (فرق ساعات السيرفر) بيتقرا «دلوقتي» مش رقم سالب.
  if (diff.inMinutes < 1) return l10n.now;
  if (diff.inMinutes < 60) {
    return l10n.countMinutesAgo(
        diff.inMinutes, AppFormats.of(l10n.localeName));
  }
  if (isArabic) return formatTimeAr(iso);
  return MaterialLocalizations.of(
    context,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(then));
}

/// أيقونة النوع ولونه: كل نوع له شكل مختلف بدل صف عام مكرر.
({IconData icon, Color tint}) _lookFor(String type) {
  if (type == 'chat_reply') {
    return (icon: Icons.chat_bubble_outline, tint: AppColors.primary);
  }
  if (type == 'refund_recorded' || type.startsWith('payment')) {
    return (icon: Icons.payments_outlined, tint: AppColors.warm);
  }
  if (type == 'quote_final' || type.startsWith('quote')) {
    return (icon: Icons.receipt_long_outlined, tint: AppColors.accentGold);
  }
  if (type == 'measurements_saved' || type.startsWith('inspection')) {
    return (icon: Icons.straighten_outlined, tint: AppColors.warm);
  }
  if (type == 'warranty_added') {
    return (icon: Icons.verified_outlined, tint: AppColors.primary);
  }
  if (type.startsWith('booking')) {
    return (icon: Icons.event_outlined, tint: AppColors.warm);
  }
  if (type == 'expert_assigned') {
    return (icon: Icons.person_outline, tint: AppColors.primary);
  }
  if (type == 'complaint_update') {
    return (icon: Icons.support_agent_outlined, tint: AppColors.warm);
  }
  if (type.startsWith('stage') || type.startsWith('request_')) {
    return (icon: Icons.build_outlined, tint: AppColors.primary);
  }
  return (icon: Icons.notifications_none, tint: AppColors.muted);
}

/// عنصر في القايمة: عنوان يوم أو إشعار.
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
    final l10n = AppLocalizations.of(context);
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
        title: Text(l10n.notifications),
        actions: [
          if (unread.isNotEmpty)
            TextButton(
              onPressed: () => _markRead(ref, unread),
              child: Text(l10n.markAllRead),
            ),
        ],
      ),
      body: async.when(
        loading: () => const AppLoadingBar(),
        error: (e, __) => AppErrorState(
          failure: failureFrom(e, operation: 'load_notifications'),
          title: l10n.loadNotificationsError,
          onRetry: () => ref.invalidate(myNotificationsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return AppEmptyState(
              title: l10n.noNotifications,
              message: l10n.noNotificationsMessage,
            );
          }

          // بنبني قايمة واحدة: عنوان يوم، وبعده إشعاراته.
          final items = <_Item>[];
          String? lastLabel;
          for (final n in rows) {
            final label = _dayLabel(context, n['created_at'] as String?);
            if (label != lastLabel) {
              items.add(_Item.header(label));
              lastLabel = label;
            }
            items.add(_Item.row(n));
          }

          return AppRefresh(
            onRefresh: () =>
                refreshAll(ref, <ProviderOrFamily>[myNotificationsProvider]),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.screenPadding,
                AppSpace.s8,
                AppSpace.screenPadding,
                AppSpace.s24,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                final label = item.label;
                if (label != null) return _DayHeader(label: label);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: _NotificationRow(
                    n: item.row!,
                    onTap: () => _open(ref, item.row!),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// الضغطة: تعليم مقروء، وبعدها فتح الوجهة حسب النوع.
  Future<void> _open(WidgetRef ref, Map<String, dynamic> n) async {
    final payload = (n['payload'] as Map?) ?? const {};
    final requestId = payload['request_id'] as String?;
    final convId = payload['conversation_id'] as String?;
    final type = n['type'] as String? ?? '';
    final id = _notifId(n);
    if (id != null) await _markRead(ref, [id]);
    if (!mounted) return;
    // إشعار التسليم بيفتح صفحة الطلب، والتقييم بقى في الدايلوج اللي بيظهر
    // لوحده أول ما العميل يفتح التطبيق.
    // إشعار رد على المحادثة بيفتح المحادثة نفسها. الإشعارات القديمة اللي
    // مفيهاش conversation_id بندوّر على محادثة الطلب من request_id.
    if (type == 'chat_reply') {
      final target =
          convId ??
          (requestId == null ? null : await _conversationFor(ref, requestId));
      if (!mounted) return;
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
      context.push('/request/$requestId');
      return;
    }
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
  }
}

/// عنوان يوم في القايمة: نص ثانوي هادي، مش عنوان بارز.
