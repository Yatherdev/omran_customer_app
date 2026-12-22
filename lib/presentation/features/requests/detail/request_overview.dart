import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/enums.dart';
import '../../../../core/error_log.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/journey_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../core/kit/app_icons.dart';
import '../../../../core/kit/app_sections.dart';
import '../../../../widgets/app_button.dart';
import '../../request/section_content.dart';
import '../../../../core/formatters.dart';
import '../../../features/payment/payment_data.dart';
import 'payments_entry_row.dart';
import 'inspection_card.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/omran_dialogs.dart';
import 'photo_sheet_view.dart';
import 'photos_kind_tabs.dart';

part 'request_overview_cards.dart';
part 'request_overview_rooms_sheet.dart';
part 'request_overview_photos_sheet.dart';
part 'request_overview_sheet_widgets.dart';

const Map<String, String> _levelLabels = <String, String>{
  'economy': 'اقتصادي',
  'balanced': 'متوازن',
  'premium': 'فاخر',
  'recommend': 'رشّح لي الأنسب',
};

const double _roomsSubGap = 14;

const double _roomsStripBottomGap = 14;

class RequestOverview extends ConsumerStatefulWidget {
  const RequestOverview({
    super.key,
    required this.request,
    required this.orderNumber,
    required this.statusLabel,
    this.photos = const <RequestPhoto>[],
    this.urls = const <String, String>{},
    this.fieldRows = const <Map<String, dynamic>>[],
    this.onStatusTap,
  });

  final Map<String, dynamic> request;
  final String orderNumber;
  final String statusLabel;
  final List<RequestPhoto> photos;
  final Map<String, String> urls;
  final List<Map<String, dynamic>> fieldRows;
  final VoidCallback? onStatusTap;

  @override
  ConsumerState<RequestOverview> createState() => _RequestOverviewState();
}

class _RequestOverviewState extends ConsumerState<RequestOverview> {
  List<RequestPhoto> _photos = const <RequestPhoto>[];
  final Map<String, String> _urls = <String, String>{};
  List<RequestPhoto> _sourcePhotos = const <RequestPhoto>[];

  String? get _requestId => widget.request['id'] as String?;

  @override
  void initState() {
    super.initState();
    _syncPhotos(widget.photos, widget.urls);
  }

  @override
  void didUpdateWidget(RequestOverview old) {
    super.didUpdateWidget(old);
    if (!identical(widget.photos, _sourcePhotos)) {
      _syncPhotos(widget.photos, widget.urls);
    }
  }

  void _syncPhotos(List<RequestPhoto> photos, Map<String, String> urls) {
    _sourcePhotos = photos;
    _photos = photos;
    _urls
      ..clear()
      ..addAll(urls);
    _ensureUrls(photos);
  }

  Future<void> _ensureUrls(List<RequestPhoto> photos) async {
    final repo = ref.read(catalogRepositoryProvider);
    final missing = <RequestPhoto>[
      for (final p in photos)
        if (!_urls.containsKey(p.id)) p,
    ];
    if (missing.isEmpty) return;
    final signed = await repo.signedUrls('request-media', <String>[
      for (final p in missing) p.storagePath,
    ]);
    if (!mounted) return;
    setState(() {
      for (final p in missing) {
        _urls[p.id] = signed[p.storagePath] ?? '';
      }
    });
  }

  void _onPhotosChanged(List<RequestPhoto> updated) {
    setState(() {
      _photos = updated;
      _sourcePhotos = updated;
    });
    _ensureUrls(updated);
  }

  List<Map<String, dynamic>> get _rooms {
    final raw = widget.request['rooms'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    final out = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is Map) out.add(Map<String, dynamic>.from(item));
    }
    return out;
  }

  String? get _bandLabel {
    final band = widget.request['budget_band'];
    if (band is! String || band.isEmpty || band == 'undecided') return null;
    for (final b in kBudgets) {
      if (b.key == band) return b.label;
    }
    return null;
  }

  String? get _rangeLabel {
    final min = widget.request['budget_min'];
    final max = widget.request['budget_max'];
    if (min is num && max is num) {
      return 'من ${arDigits(min)} إلى ${arDigits(max)}';
    }
    if (min is num) return 'من ${arDigits(min)}';
    if (max is num) return 'حتى ${arDigits(max)}';
    return null;
  }

  String? get _singleRoomName {
    final rooms = _rooms;
    if (rooms.length == 1) {
      final name = rooms.first['name_ar'];
      if (name is String && name.trim().isNotEmpty) return name.trim();
    }
    return null;
  }

  String get _singleRoomValue => _singleRoomName ?? 'أوضة';

  int get _fallbackStep {
    final raw = widget.request['status'];
    final status = raw is String
        ? RequestStatus.values.firstWhere(
            (e) => e.dbValue == raw,
            orElse: () => RequestStatus.draft,
          )
        : RequestStatus.draft;
    switch (status) {
      case RequestStatus.draft:
      case RequestStatus.submitted:
      case RequestStatus.cancelled:
      case RequestStatus.rejected:
        return 1;
      case RequestStatus.inReview:
      case RequestStatus.awaitingCustomer:
        return 2;
      case RequestStatus.verificationRequested:
      case RequestStatus.quoted:
      case RequestStatus.negotiating:
        return 3;
      case RequestStatus.awaitingContract:
      case RequestStatus.contracted:
      case RequestStatus.inProduction:
      case RequestStatus.readyForDelivery:
      case RequestStatus.delivered:
      case RequestStatus.closed:
        return 4;
    }
  }

  ({int count, int current}) _stepState(Map<String, dynamic>? journey) {
    final steps = journey?['steps'];
    if (steps is! List || steps.isEmpty) {
      return (count: 4, current: _fallbackStep);
    }
    bool hasDate(int i) {
      if (i >= steps.length || steps[i] is! Map) return false;
      return (steps[i] as Map)['date'] != null;
    }

    final count = hasDate(3) ? 6 : 4;
    var current = count;
    for (var i = 0; i < count; i++) {
      if (!hasDate(i)) {
        current = i + 1;
        break;
      }
    }
    return (count: count, current: current);
  }

  /// تلميح قصير تحت اسم المرحلة في الخط — مش نص الملاحظة.
  /// الملاحظة نفسها بتتقرا في شاشة المراجعة، مش هنا.
  String? _reviewSubtitle(Map<String, dynamic>? data) {
    if (data == null) return null;
    final changes = data['changes'] as List? ?? const [];
    for (final c in changes) {
      if (c is Map && c['state'] == 'pending') {
        return null;
      }
    }
    final review = data['review'];
    if (review is Map) {
      final notes = review['notes'] as List? ?? const [];
      if (notes.isNotEmpty && notes.first is Map) {
        final body = (notes.first as Map)['body'];
        if (body is String && body.trim().isNotEmpty) return 'محتاج توضيح';
      }
    }
    return null;
  }

  void _openStage(int index) {
    final id = _requestId;
    if (id == null) return;
    switch (index) {
      case 1:
        context.push('/order/$id/review');
      case 2:
        final hasQuote = ref.read(orderJourneyProvider(id)).valueOrNull?['has_quote'];
        if (hasQuote == false) {
          showOmranToast(context, 'لسه مفيش عرض على الطلب ده');
          return;
        }
        context.push('/request/$id/quote-doc');
      case 3:
        context.push('/order/$id/contract');
      case 4:
        context.push('/request/$id/payments');
      case 5:
        context.push('/order/$id/production');
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _rooms;
    final band = _bandLabel;
    final range = _rangeLabel;
    final hasBudget = band != null || range != null;
    final hasCells = true;
    final requestId = _requestId;
    final reviewData = requestId == null
        ? null
        : ref.watch(orderReviewProvider(requestId)).valueOrNull;
    final journey = requestId == null
        ? null
        : ref.watch(orderJourneyProvider(requestId)).valueOrNull;
    final stepState = _stepState(journey);
    final status = widget.request['status'];

    final reason = (widget.request['rejection_reason'] as String?)?.trim();
    final due = requestId == null
        ? null
        : ref.watch(myDuePaymentsProvider).valueOrNull?[requestId];
    final payments = requestId == null
        ? const <OrderPaymentRow>[]
        : ref.watch(orderPaymentsProvider(requestId)).valueOrNull ??
            const <OrderPaymentRow>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (due != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
            child: InkWell(
              onTap: () => context.push('/request/$requestId/payments'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.warmBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.payments_outlined,
                        size: 18, color: AppColors.warm),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'عليك دفعة مستحقة',
                            style: AppText.of(context).caption.copyWith(color: AppColors.warm),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatEgp(due.totalEgp)} · اضغط عشان تدفع',
                            style: AppText.of(context).caption.copyWith(color: AppColors.warm),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        size: 18, color: AppColors.warm),
                  ],
                ),
              ),
            ),
          ),
        if (widget.request['status'] == 'rejected') ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OmranBanner(
                  message: reason == null || reason.isEmpty
                      ? 'الورشة رجّعت الطلب للتعديل. عدّل اللي مطلوب وابعته تاني.'
                      : 'الورشة رجّعت الطلب للتعديل: $reason',
                  tone: OmranBannerTone.warning,
                  iconPaths: OmranIcons.alert,
                ),
                const SizedBox(height: AppSpace.x3),
                AppButton(
                  label: 'عدّل وابعت تاني',
                  onPressed: () =>
                      context.push('/request/${widget.request['id']}/review'),
                ),
                const SizedBox(height: AppSpace.x4),
              ],
            ),
          ),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'طلب رقم ${ltrIsolate(widget.orderNumber)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).caption.copyWith(color: AppColors.primary),
                ),
              ),
              SizedBox(width: context.sizes.d(2 * Sizes.designWidth / 100).clamp(6, 10)),
              _StatusChip(label: widget.statusLabel, onTap: widget.onStatusTap),
            ],
          ),
        ),
        SizedBox(height: context.sizes.d(3.2 * Sizes.designWidth / 100).clamp(9, 15)),
        if (status == 'cancelled' || status == 'rejected') ...[
          Center(child: _TerminalChip(cancelled: status == 'cancelled')),
          SizedBox(height: context.sizes.d(2 * Sizes.designWidth / 100).clamp(6, 10)),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
          child: JourneyTimeline(
            step: stepState.current,
            stepCount: stepState.count,
            onStageTap: _openStage,
            interactiveStages: const {1, 2, 3, 4, 5},
            subtitleFor: (i) => i == 1 ? _reviewSubtitle(reviewData) : null,
          ),
        ),
        if (requestId != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
            child: InspectionCard(
              requestId: requestId,
              request: widget.request,
              fieldRows: widget.fieldRows,
            ),
          ),
        if (hasBudget || hasCells) ...[
          SizedBox(height: context.sizes.d(3.2 * Sizes.designWidth / 100).clamp(9, 15)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
            child: Text(
              'تفاصيل طلبك',
              style: AppText.of(context).caption.copyWith(color: AppColors.ink),
            ),
          ),
          if (hasBudget) ...[
            SizedBox(height: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 12)),
            _BudgetStrip(band: band, range: range),
          ],
          if (hasCells) ...[
            SizedBox(height: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 12)),
            _CellsCard(
              rooms: rooms,
              singleRoomValue: _singleRoomValue,
              photoCount: _photos.length,
              onRooms: _openRoomsSheet,
              onPhotos: _openPhotosSheet,
            ),
          ],
        ],
        if (payments.isNotEmpty) ...[
          SizedBox(height: context.sizes.d(2.4 * Sizes.designWidth / 100).clamp(7, 12)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
            child: PaymentsEntryRow(
              due: due,
              onTap: () => context.push('/request/$requestId/payments'),
            ),
          ),
        ],
      ],
    );
  }

  void _openRoomsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _RoomsSheet(
        request: widget.request,
        rooms: _rooms,
        singleRoomName: _singleRoomValue,
        photos: _photos,
        urls: _urls,
        fieldRows: widget.fieldRows,
      ),
    );
  }

  void _openPhotosSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _PhotosSheet(
        requestId: _requestId,
        rooms: _rooms,
        singleRoomName: _singleRoomValue,
        photos: _photos,
        urls: _urls,
        onChanged: _onPhotosChanged,
      ),
    );
  }
}
