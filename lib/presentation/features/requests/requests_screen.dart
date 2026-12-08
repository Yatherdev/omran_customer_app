import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../../data/realtime_db_tick.dart';

/// Arabic label for a request status, shared by C19 and the detail screen.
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

/// Tab grouping for C19: current work, drafts, finished requests.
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

/// C19 My requests [p35]: tabs current / drafts / completed.
/// Empty state: «لسه ما عندكش طلبات».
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

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلباتي'),
          bottom: TabBar(
            onTap: (i) => setState(
              () => _tab = _RequestsTab.values[i],
            ),
            tabs: const [
              Tab(text: 'الحالية'),
              Tab(text: 'المسودات'),
              Tab(text: 'المنتهية'),
            ],
          ),
        ),
        body: requests.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل طلباتك',
            onRetry: () => ref.invalidate(myRequestsProvider),
          ),
          data: (items) {
            final filtered = items
                .where((r) => _inTab(
                      _tab,
                      r['status'] as String? ?? 'draft',
                      r['draft'] as bool? ?? true,
                    ))
                .toList();
            if (filtered.isEmpty) {
              return const AppEmptyState(
                title: 'لسه ما عندكش طلبات',
                message: 'ابدأ أول طلب وهيظهر هنا',
              );
            }
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(myRequestsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.x3),
                itemBuilder: (_, i) => _RequestCard(request: filtered[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});

  final Map<String, dynamic> request;

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلب';
    final status = request['status'] as String? ?? 'draft';
    final rejected = status == 'rejected';
    final createdAt = DateTime.tryParse(
      request['created_at'] as String? ?? '',
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      onTap: () => context.push('/request/${request['id']}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category, style: AppText.section),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  createdAt == null
                      ? ''
                      : DateFormat('d MMM yyyy', 'ar').format(createdAt),
                  style: AppText.caption,
                ),
                if (rejected &&
                    (request['rejection_reason'] as String?)?.isNotEmpty ==
                        true) ...[
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    request['rejection_reason'] as String,
                    style: AppText.caption.copyWith(color: AppColors.clay700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x2,
              vertical: AppSpacing.x1,
            ),
            decoration: BoxDecoration(
              color: rejected
                  ? AppColors.clay100
                  : AppColors.sage100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              requestStatusLabel(status),
              style: AppText.tiny.copyWith(
                color: rejected ? AppColors.clay700 : AppColors.sage700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
