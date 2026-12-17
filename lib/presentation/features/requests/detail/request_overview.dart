// تفاصيل طلبك — سطر العلوي + كارت الرحلة + شريط الميزانية + خانتين
// (الأوض / الصور) بيفتحوا شيتين. كل المقاسات بتعدّي على _s() والمفيش
// IntrinsicHeight ولا OverflowBox ولا LayoutBuilder.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/enums.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/journey_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../core/kit/app_icons.dart';
import '../../../../core/kit/app_sections.dart';
import '../../../../widgets/app_banner.dart';
import '../../../../widgets/app_button.dart';
import '../../request/section_content.dart';
import '../../../../core/error_log.dart';
import '../../../../core/formatters.dart';
import '../../../features/payment/payment_data.dart';
import '../../../../widgets/app_toast.dart';
import '../../../../core/theme/theme.dart';

part 'request_overview_cards.dart';
part 'request_overview_rooms_sheet.dart';
part 'request_overview_photos_sheet.dart';
part 'request_overview_sheet_widgets.dart';

// ألوان من ثيم التطبيق بس — مفيش hex في الملف ده.
const Color _cInk = AppColors.ink;
const Color _cBrown = AppColors.primary;
const Color _cOrange = AppColors.orange;
const Color _cCream = AppColors.paperAlt;
const Color _cStrip = AppColors.accentSoft;
const Color _cLine = AppColors.border2;
const Color _cCardLine = AppColors.border2;
const Color _cSoftLine = AppColors.divider;
const Color _cRowLine = AppColors.divider;
const Color _cDotEmpty = AppColors.border2;
const Color _cSub = AppColors.ink2;
const Color _cFaint = AppColors.ink3;
const Color _cTodoLabel = AppColors.ink3;
const Color _cSheet = AppColors.ground;
const Color _cHandle = AppColors.border2;
const Color _cClose = AppColors.paper;
const Color _cPhotoBg = AppColors.paperAlt;
const Color _cThumbLine = AppColors.border2;
const Color _cHint = AppColors.ink3;
const Color _cJourneyDone = AppColors.primary;
const Color _cJourneyTodo = AppColors.border2;
const Color _cNameDone = AppColors.ink2;
const Color _cNameTodo = AppColors.ink3;

/// المسافة بين سطر العدد وأول عنصر تحته في الشيتين.
const double _roomsSubGap = 14;

/// المسافة بين شريط الأوض والكارت اللي تحته.
const double _roomsStripBottomGap = 14;

const Map<String, String> _levelLabels = <String, String>{
  'economy': 'اقتصادي',
  'balanced': 'متوازن',
  'premium': 'فاخر',
  'recommend': 'رشّح لي الأنسب',
};

/// مقياس المقاسات: القيمة بـ cqw متقيدة بين حد أدنى وأقصى.
double _s(BuildContext context, double cqw, double min, double max) {
  final w = MediaQuery.sizeOf(context).width;
  return (cqw * w / 100).clamp(min, max);
}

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
    for (final p in photos) {
      if (_urls.containsKey(p.id)) continue;
      try {
        _urls[p.id] = await repo.signedUrl('request-media', p.storagePath);
      } catch (e) {
        logError('request_overview._ensureUrls', e);
        _urls[p.id] = '';
      }
    }
    if (mounted) setState(() {});
  }

  /// الشيتات بترجع القايمة الجديدة بعد أي إضافة/حذف.
  void _onPhotosChanged(List<RequestPhoto> updated) {
    setState(() {
      _photos = updated;
      _sourcePhotos = updated;
    });
    _ensureUrls(updated);
  }

  // ---------------------------------------------------------------------------
  // قراءة الداتا
  // ---------------------------------------------------------------------------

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
    // الطلب المفرد بقى ليه صف أوضة، فاسم الأوضة بييجي من name_ar بتاعه —
    // والحقول القديمة (room_name_ar…) بقت احتياطي للطلبات القديمة بس.
    final rooms = _rooms;
    if (rooms.length == 1) {
      final name = rooms.first['name_ar'];
      if (name is String && name.trim().isNotEmpty) return name.trim();
    }
    final raw =
        widget.request['room_name_ar'] ??
        widget.request['section_name_ar'] ??
        widget.request['room_label'];
    if (raw is! String) return null;
    final text = raw.trim();
    return text.isEmpty ? null : text;
  }

  /// اسم أوضة الطلب المفرد — «أوضة» لو مفيش اسم في الداتا.
  String get _singleRoomValue => _singleRoomName ?? 'أوضة';

  // ---------------------------------------------------------------------------
  // خطوة الرحلة الحالية من حالة الطلب (١ لـ٤).
  // ---------------------------------------------------------------------------

  int get _currentStep {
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

  /// سطر فرعي لصف «مراجعة فنية»: أول ملاحظة من الفريق. لو فيه طلب
  /// تعديل معلّق بيرجّع null — مفيش سطر خالص تحت اسم الخطوة.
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
        if (body is String && body.trim().isNotEmpty) return body;
      }
    }
    return null;
  }

  /// ثلاث مراحل ليها مدخل. «استلام الطلب» صف للعرض بس.
  void _openStage(int index) {
    final id = _requestId;
    if (id == null) return;
    switch (index) {
      case 1:
        context.push('/order/$id/review');
      case 2:
        // مفيش عرض = مفيش صفحة عرض. الزرار بيقفل بدل ما يودي على صفحة فاضية.
        // المصدر: get_order_journey (has_quote)، مش صف الطلب.
        final hasQuote = ref.read(orderJourneyProvider(id)).valueOrNull?['has_quote'];
        if (hasQuote == false) {
          showAppToast(context, 'لسه مفيش عرض على الطلب ده');
          return;
        }
        context.push('/request/$id/quote-doc');
      case 3:
        final status = widget.request['status'];
        final signed =
            status == 'contracted' ||
            status == 'in_production' ||
            status == 'ready_for_delivery' ||
            status == 'delivered' ||
            status == 'closed';
        context.push(signed ? '/order/$id/production' : '/order/$id/contract');
      default:
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // الواجهة
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final rooms = _rooms;
    final band = _bandLabel;
    final range = _rangeLabel;
    final hasBudget = band != null || range != null;
    // خانة «الأوض» بتظهر دايماً: بالعدد في الفرش الكامل وباسم
    // الأوضة في المفرد — فالكارت نفسه بيظهر دايماً.
    final hasCells = true;
    final requestId = _requestId;
    final reviewData = requestId == null
        ? null
        : ref.watch(orderReviewProvider(requestId)).valueOrNull;
    // البانر وزرار العرض بيقروا من هنا: نفس مصدر الرحلة.
    if (requestId != null) ref.watch(orderJourneyProvider(requestId));

    final reason = (widget.request['rejection_reason'] as String?)?.trim();
    final due = requestId == null
        ? null
        : ref.watch(myDuePaymentsProvider).valueOrNull?[requestId];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (due != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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
                            style: TextStyle(
                              fontSize: context.sizes.f(12.5),
                              fontWeight: FontWeight.w700,
                              color: AppColors.warm,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatEgp(due.totalEgp)} · اضغط عشان تدفع',
                            style: TextStyle(
                              fontSize: context.sizes.f(11),
                              color: AppColors.warm,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left,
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
                AppBanner(
                  message: reason == null || reason.isEmpty
                      ? 'الورشة رجّعت الطلب للتعديل. عدّل اللي مطلوب وابعته تاني.'
                      : 'الورشة رجّعت الطلب للتعديل: $reason',
                  tone: AppBannerTone.warning,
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
        // السطر العلوي: رقم الطلب يمين + شيب الحالة شمال.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'طلب رقم ${widget.orderNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: _s(context, 3.2, 11, 13.5),
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: _cBrown,
                  ),
                ),
              ),
              SizedBox(width: _s(context, 2, 6, 10)),
              _StatusChip(label: widget.statusLabel, onTap: widget.onStatusTap),
            ],
          ),
        ),
        SizedBox(height: _s(context, 3.2, 9, 15)),
        // كارت الرحلة.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
          child: _JourneyCard(
            step: _currentStep,
            onStageTap: _openStage,
            interactiveStages: const {1, 2, 3},
            subtitleFor: (i) => i == 1 ? _reviewSubtitle(reviewData) : null,
          ),
        ),
        if (hasBudget || hasCells) ...[
          SizedBox(height: _s(context, 3.2, 9, 15)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
            child: Text(
              'تفاصيل طلبك',
              style: TextStyle(
                fontSize: _s(context, 4.1, 13.5, 17),
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          if (hasBudget) ...[
            SizedBox(height: _s(context, 2.4, 7, 12)),
            _BudgetStrip(band: band, range: range),
          ],
          if (hasCells) ...[
            SizedBox(height: _s(context, 2.4, 7, 12)),
            _CellsCard(
              rooms: rooms,
              singleRoomValue: _singleRoomValue,
              photoCount: _photos.length,
              onRooms: _openRoomsSheet,
              onPhotos: _openPhotosSheet,
            ),
          ],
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