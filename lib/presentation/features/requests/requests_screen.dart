import '../../../core/formatters.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../new_request/room_localization.dart';
import '../../../data/request_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_feedback.dart';
import '../../../core/theme/theme.dart';
import 'requests_view.dart';
import '../../../widgets/omran_surfaces.dart';
import '../../../widgets/app_refresh.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/app_failure.dart';

/// Arabic label for a request status, shared by the detail screen.
String requestStatusLabel(String dbValue) => switch (dbValue) {
  'draft' => 'مسودة',
  'submitted' => 'وصلتنا، بنراجع',
  'in_review' => 'قيد المراجعة',
  'awaiting_customer' => 'مستني ردك',
  'quoted' => 'فيه عرض سعر',
  'negotiating' => 'تفاوض',
  'verification_requested' => 'قيد التحقق',
  'awaiting_contract' => 'مستني التعاقد',
  'contracted' => 'متعاقد',
  'in_production' => 'في التصنيع',
  'ready_for_delivery' => 'جاهز للتسليم',
  'delivered' => 'اتسلم',
  'closed' => 'مقفل',
  'cancelled' => 'ملغي',
  'rejected' => 'محتاج تعديل',
  _ => dbValue,
};

/// نفس الاسم باللغة اللي العميل شايفها — الشاشات المترجمة بتستخدم دي.
String requestStatusLabelL10n(AppLocalizations l10n, String dbValue) =>
    switch (dbValue) {
      'draft' => l10n.draft,
      'submitted' => l10n.receivedUnderReview,
      'in_review' => l10n.review,
      'awaiting_customer' => l10n.waitingReply,
      'quoted' => l10n.quoteReady,
      'negotiating' => l10n.negotiating,
      'verification_requested' => l10n.beingVerified,
      'awaiting_contract' => l10n.awaitingContract,
      'contracted' => l10n.contracted,
      'in_production' => l10n.production,
      'ready_for_delivery' => l10n.readyDelivery,
      'delivered' => l10n.delivered,
      'closed' => l10n.closed,
      'cancelled' => l10n.cancelled,
      'rejected' => l10n.needsChanges,
      _ => dbValue,
    };

/// Tab grouping: current work, drafts, finished requests.
enum RequestsTab { current, drafts, completed }

final myRequestsProvider = FutureProvider.autoDispose((ref) async {
    ref.watch(realtimeTickProvider(DbTickKind.orders)); // realtime refresh
  return ref.watch(requestRepositoryProvider).fetchMyRequests();
});

/// تاب الصف في قايمة «طلباتي».
///
/// المسودة الملغية مش مسودة: الحالة cancelled كفاية عشان الصف يخرج من
/// «المسودات» وينزل «المنتهية»، من غير أي خطوة تانية على العميل بعد
/// الإلغاء.
@visibleForTesting
bool inRequestsTab(RequestsTab tab, String status, bool draft) {
  switch (tab) {
    case RequestsTab.drafts:
      return (draft || status == 'draft') && status != 'cancelled';
    case RequestsTab.completed:
      return const {'delivered', 'closed', 'cancelled'}.contains(status);
    case RequestsTab.current:
      return !draft &&
          status != 'draft' &&
          !const {'delivered', 'closed', 'cancelled'}.contains(status);
  }
}

/// My requests: tabs current / drafts / completed — قائمة مضغوطة
/// في شيت واحد بفواصل رفيعة. Empty state: «لسه ما عندكش طلبات».
class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key});

  @override
  ConsumerState<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends ConsumerState<RequestsScreen> {
  RequestsTab _tab = RequestsTab.current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    final requests = ref.watch(myRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: requests.when(
          loading: () => const AppLoadingBar(),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_requests'),
            title: l10n.conversationLoadError,
            onRetry: () => ref.invalidate(myRequestsProvider),
          ),
          data: (items) {
            final filtered = items
                .where(
                  (r) => inRequestsTab(
                    _tab,
                    r['status'] as String? ?? 'draft',
                    r['draft'] as bool? ?? true,
                  ),
                )
                .toList();
            return AppRefresh(
              onRefresh: () =>
                  refreshAll(ref, <ProviderOrFamily>[myRequestsProvider]),
              child: RequestsView(
                tabIndex: _tab.index,
                onTab: (i) => setState(() => _tab = RequestsTab.values[i]),
                emptyTitle: l10n.noRequestsYet,
                emptyBody: l10n.startFirstRequestIt,
                children: <Widget>[
                  for (final r in filtered)
                    OmranRequestRow(
                      // اسم القسم بييجي من الداتابيز عربي؛ في الإنجليزي
                      // بيتترجم بنفس خرايط الأوض اللي بستخدمها باقي الشاشات.
                      title: localizedRoomNameFromArabic(
                        l10n,
                        (r['categories'] as Map?)?['name_ar'] as String? ??
                            l10n.request,
                        isArabic: f.isArabic,
                      ),
                      orderLine: [
                        if ((r['order_number'] as String?)?.trim()
                            case final String no when no.isNotEmpty)
                          ltrIsolate(no),
                        if (DateTime.tryParse(r['created_at'] as String? ?? '')
                            case final DateTime at)
                          f.digits(
                            DateFormat(
                              'd MMM yyyy',
                              l10n.localeName,
                            ).format(at),
                          ),
                      ].join(' · '),
                      status: requestStatusLabelL10n(
                        l10n,
                        r['status'] as String? ?? 'draft',
                      ),
                      tone: _toneOf(r['status'] as String? ?? 'draft'),
                      onTap: () => context.push('/request/${r['id']}'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// حالة الطلب → نغمة الشريحة.
  static OmranPillTone _toneOf(String status) => switch (status) {
    'delivered' || 'completed' || 'closed' => OmranPillTone.success,
    'cancelled' || 'rejected' => OmranPillTone.danger,
    'draft' => OmranPillTone.quiet,
    _ => OmranPillTone.warm,
  };
}
