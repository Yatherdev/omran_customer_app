import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/request_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../theme/app_tokens.dart';
import '../../widgets/feedback.dart';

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

/// C19 My requests: tabs current / drafts / completed — قائمة مضغوطة
/// في شيت واحد بفواصل رفيعة. Empty state: «لسه ما عندكش طلبات».
class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key});

  @override
  ConsumerState<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends ConsumerState<RequestsScreen> {
  _RequestsTab _tab = _RequestsTab.current;

  // كل المقاسات بتتضرب في k (عرض الشاشة ÷ ٤١٢، محصورة ٠٫٧٨–١٫١٥).
  static const double _kBase = 412;
  static const double _kMin = 0.78;
  static const double _kMax = 1.15;

  static const double _titleSize = 22;
  static const double _titleTopPad = 14;
  static const double _sidePad = 22;
  static const double _titleLineHeight = 1.5;

  static const double _tabsGap = 14;
  static const double _tabsHeight = 42;
  static const double _tabsRadius = 21;
  static const double _tabsInnerPad = 3;
  static const double _tabRadius = 18;
  static const double _tabFontSize = 12.5;

  static const double _sheetGap = 18;
  static const double _sheetRadius = 16;
  static const double _sheetBottomPad = 22;
  static const double _rowPad = 16;

  static const double _nameSize = 15.5;
  static const double _metaSize = 11;
  static const double _nameToDateGap = 3;
  static const double _statusDot = 5;
  static const double _dotToText = 6;
  static const double _textToChevron = 9;
  static const double _chevronSize = 13;
  static const double _blockToStatus = 8;

  String _tabLabel(_RequestsTab t) => switch (t) {
        _RequestsTab.current => 'الحالية',
        _RequestsTab.drafts => 'المسودات',
        _RequestsTab.completed => 'المنتهية',
      };

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(myRequestsProvider);
    final k = (MediaQuery.sizeOf(context).width / _kBase)
        .clamp(_kMin, _kMax);

    return Scaffold(
      backgroundColor: AppColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            // العنوان والتابات ثابتين — المحتوى تحتهم بس هو اللي بيتغير.
            Padding(
              padding: EdgeInsets.fromLTRB(
                _sidePad * k,
                _titleTopPad * k,
                _sidePad * k,
                0,
              ),
              child: Column(
                children: [
                  Text(
                    'طلباتي',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: _fs(k, _titleSize),
                      fontWeight: FontWeight.w700,
                      height: _titleLineHeight,
                      color: AppColors.ordersInk,
                    ),
                  ),
                  SizedBox(height: _tabsGap * k),
                  _tabBar(k),
                ],
              ),
            ),
            Expanded(child: _content(k, requests)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    double k,
    AsyncValue<List<Map<String, dynamic>>> requests,
  ) {
    return requests.when(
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
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              _sidePad * k,
              _sheetGap * k,
              _sidePad * k,
              _sheetBottomPad * k,
            ),
            children: [_sheet(filtered, k)],
          ),
        );
      },
    );
  }

  Widget _tabBar(double k) {
    return Material(
      color: AppColors.ordersTrack,
      borderRadius: BorderRadius.circular(_tabsRadius * k),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: _tabsHeight * k,
        child: Padding(
          padding: EdgeInsets.all(_tabsInnerPad * k),
          child: Row(
            children: [
              for (final t in _RequestsTab.values)
                Expanded(child: _tabItem(t, k)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabItem(_RequestsTab t, double k) {
    final selected = t == _tab;
    return InkWell(
      onTap: () => setState(() => _tab = t),
      borderRadius: BorderRadius.circular(_tabRadius * k),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.paperAlt : Colors.transparent,
          borderRadius: BorderRadius.circular(_tabRadius * k),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _tabLabel(t),
            maxLines: 1,
            style: TextStyle(
              fontSize: _fs(k, _tabFontSize),
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.ordersInk : AppColors.ordersInkSoft,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(List<Map<String, dynamic>> items, double k) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.paperAlt,
        border: Border.all(
          color: AppColors.iconSquareBorder,
          width: k,
        ),
        borderRadius: BorderRadius.circular(_sheetRadius * k),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: k,
                thickness: k,
                color: AppColors.iconSquareBorder,
              ),
            _OrderRow(request: items[i], k: k),
          ],
        ],
      ),
    );
  }
}

/// عامل المقاس المشترك: مقاس × k مع حد أدنى للخط ١٠.
double _fs(double k, double base) => (base * k).clamp(10, 999);

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.request, required this.k});

  final Map<String, dynamic> request;
  final double k;

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلب';
    final status = request['status'] as String? ?? 'draft';
    final createdAt = DateTime.tryParse(
      request['created_at'] as String? ?? '',
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/request/${request['id']}'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _RequestsScreenState._rowPad * k,
          vertical: _RequestsScreenState._rowPad * k,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _fs(k, _RequestsScreenState._nameSize),
                      fontWeight: FontWeight.w600,
                      height: _RequestsScreenState._titleLineHeight,
                      color: AppColors.ordersInk,
                    ),
                  ),
                  SizedBox(
                    height: _RequestsScreenState._nameToDateGap * k,
                  ),
                  Text(
                    createdAt == null
                        ? ''
                        : DateFormat('d MMM yyyy', 'ar').format(createdAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _fs(k, _RequestsScreenState._metaSize),
                      fontWeight: FontWeight.w400,
                      height: _RequestsScreenState._titleLineHeight,
                      color: AppColors.ordersDate,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: _RequestsScreenState._blockToStatus * k),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: _RequestsScreenState._statusDot * k,
                    height: _RequestsScreenState._statusDot * k,
                    decoration: const BoxDecoration(
                      color: AppColors.ordersStatus,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: _RequestsScreenState._dotToText * k),
                  Flexible(
                    child: Text(
                      requestStatusLabel(status),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _fs(k, _RequestsScreenState._metaSize),
                        fontWeight: FontWeight.w600,
                        color: AppColors.ordersStatus,
                      ),
                    ),
                  ),
                  SizedBox(width: _RequestsScreenState._textToChevron * k),
                  Icon(
                    Icons.chevron_left,
                    size: _RequestsScreenState._chevronSize * k,
                    color: AppColors.ordersChevron,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
