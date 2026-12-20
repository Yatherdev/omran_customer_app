import '../../../core/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/request_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/feedback.dart';
import '../../../core/theme/theme.dart';
import 'requests_view.dart';
import '../../../widgets/omran_surfaces.dart';
import '../../../widgets/app_refresh.dart';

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

/// Tab grouping: current work, drafts, finished requests.
enum _RequestsTab { current, drafts, completed }

final myRequestsProvider = FutureProvider((ref) async {
  ref.watch(realtimeDbTickProvider); // realtime refresh
  return ref.watch(requestRepositoryProvider).fetchMyRequests();
});

bool _inTab(_RequestsTab tab, String status, bool draft) {
  switch (tab) {
    case _RequestsTab.drafts:
      return draft || status == 'draft';
    case _RequestsTab.completed:
      return const {'delivered', 'closed', 'cancelled'}.contains(status);
    case _RequestsTab.current:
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
  _RequestsTab _tab = _RequestsTab.current;


  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(myRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: requests.when(
          loading: () => const RequestsView(
            tabIndex: 0,
            onTab: _noTab,
            emptyTitle: 'بتنزّل طلباتك',
            emptyBody: 'استنى لحظة',
            loading: true,
            children: <Widget>[],
          ),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل طلباتك',
            onRetry: () => ref.invalidate(myRequestsProvider),
          ),
          data: (items) {
            final filtered = items
                .where(
                  (r) => _inTab(
                    _tab,
                    r['status'] as String? ?? 'draft',
                    r['draft'] as bool? ?? true,
                  ),
                )
                .toList();
            return AppRefresh(
              onRefresh: () => refreshAll(ref, <FutureProvider<dynamic>>[
                myRequestsProvider,
              ]),
              child: RequestsView(
                tabIndex: _tab.index,
                onTab: (i) => setState(() => _tab = _RequestsTab.values[i]),
                emptyTitle: 'لسه ما عندكش طلبات',
                emptyBody: 'ابدأ أول طلب وهيظهر هنا',
                children: <Widget>[
                  for (final r in filtered)
                    OmranRequestRow(
                      title: (r['categories'] as Map?)?['name_ar'] as String? ??
                          'طلب',
                      orderLine: [
                        if ((r['order_number'] as String?)?.trim()
                            case final String no when no.isNotEmpty)
                          ltrIsolate(no),
                        if (DateTime.tryParse(
                                r['created_at'] as String? ?? '')
                            case final DateTime at)
                          toArabicDigits(
                            DateFormat('d MMM yyyy', 'ar').format(at),
                          ),
                      ].join(' · '),
                      status: requestStatusLabel(r['status'] as String? ?? 'draft'),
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

  static void _noTab(int _) {}
}
