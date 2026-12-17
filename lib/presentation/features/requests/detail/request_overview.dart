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

// -----------------------------------------------------------------------------
// شيب الحالة
// -----------------------------------------------------------------------------

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: _s(context, 2.6, 8, 11),
        vertical: _s(context, 0.7, 2, 4),
      ),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _cLine),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: _s(context, 2.4, 8.5, 10.5),
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: _cOrange,
        ),
      ),
    );
    if (onTap == null) return chip;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: chip,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// كارت الرحلة — ٤ خطوات بخط متصل ونقط
// -----------------------------------------------------------------------------

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.step,
    this.onStageTap,
    this.interactiveStages = const <int>{},
    this.subtitleFor,
  });

  /// الخطوة الحالية من ١ لـ٤.
  final int step;

  /// فتح مرحلة من الخطوات — null للخطوات اللي مش مدخل.
  final void Function(int index)? onStageTap;

  /// أرقام الخطوات القابلة للضغط (١ لـ٣ — «استلام الطلب» عرض بس).
  final Set<int> interactiveStages;

  /// سطر فرعي اختياري تحت اسم الخطوة (زي ملاحظة المراجعة).
  final String? Function(int index)? subtitleFor;

  static const List<String> _labels = <String>[
    'استلام الطلب',
    'مراجعة فنية',
    'عرض السعر',
    'تأكيد التنفيذ',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: _s(context, 2.7, 8, 13),
        horizontal: _s(context, 3.4, 10, 15),
      ),
      decoration: BoxDecoration(
        color: _cCream,
        borderRadius: BorderRadius.circular(_s(context, 4, 12, 18)),
        border: Border.all(color: _cCardLine),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _labels.length; i++) ...[
            if (i > 0) SizedBox(height: _s(context, 1.5, 4, 8)),
            _JourneyRow(
              label: _labels[i],
              index: i,
              step: step,
              first: i == 0,
              last: i == _labels.length - 1,
              subtitle: subtitleFor?.call(i),
              onTap:
                  onStageTap != null &&
                      interactiveStages.contains(i) &&
                      i <= step - 1
                  ? () => onStageTap!(i)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _JourneyRow extends StatelessWidget {
  const _JourneyRow({
    required this.label,
    required this.index,
    required this.step,
    required this.first,
    required this.last,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final int index;
  final int step;
  final bool first;
  final bool last;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final done = index < step - 1;
    final current = index == step - 1;
    final baseH = _s(context, 7.6, 30, 38);
    // السطر الفرعي (ملاحظة المراجعة) بيزوّد ارتفاع الصف بس لما يكون موجود.
    final rowH = subtitle == null ? baseH : baseH + _s(context, 5.5, 20, 26);
    final dotColW = _s(context, 4, 13, 16);
    final dotSize = current ? _s(context, 3.4, 11, 14) : _s(context, 2.2, 7, 9);
    final centerY = rowH / 2;

    // لون كل نص خط: اللي فوق النقطة بلون الخطوة اللي قبله، واللي تحتها
    // بلون الخطوة دي — عشان «تم» يخلّي الخط البني يوصل للنقطة الجاية.
    final topDone = index - 1 < step - 1 && index > 0;
    final bottomDone = index < step - 1 && !last;

    final row = SizedBox(
      height: rowH,
      child: Row(
        children: [
          SizedBox(
            width: dotColW,
            child: Stack(
              children: [
                // الخط الرأسي ورا النقطة — بيكمّل من حافة الصف للتانية.
                if (!first || !last)
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: first ? centerY : 0,
                    bottom: last ? centerY : 0,
                    child: Column(
                      children: [
                        if (!first)
                          Container(
                            height: rowH / 2,
                            width: 2,
                            color: topDone ? _cJourneyDone : _cJourneyTodo,
                          ),
                        if (!last)
                          Container(
                            height: rowH / 2,
                            width: 2,
                            color: bottomDone ? _cJourneyDone : _cJourneyTodo,
                          ),
                      ],
                    ),
                  ),
                Center(child: _dot(dotSize, done, current)),
              ],
            ),
          ),
          SizedBox(width: _s(context, 2.4, 7, 11)),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: _s(context, 2.8, 9, 11.5),
                          height: 1.45,
                          fontWeight: current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: done
                              ? _cNameDone
                              : current
                              ? _cInk
                              : _cNameTodo,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: _s(context, 0.8, 2, 4)),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: _s(context, 2.4, 8, 10),
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: _cSub,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: _s(context, 2, 6, 10)),
                Expanded(child: Container(height: 1, color: _cSoftLine)),
                SizedBox(width: _s(context, 2, 6, 10)),
                Text(
                  done
                      ? 'تم'
                      : current
                      ? (onTap != null ? 'اضغط هنا' : 'الآن')
                      : 'لم يبدأ',
                  style: TextStyle(
                    fontSize: _s(context, 2.4, 8, 10),
                    height: 1.2,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    color: done
                        ? _cSub
                        : current
                        ? _cOrange
                        : _cTodoLabel,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(onTap: onTap, child: row),
    );
  }

  Widget _dot(double size, bool done, bool current) {
    if (current) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _cOrange,
          boxShadow: const <BoxShadow>[
            BoxShadow(color: _cCream, spreadRadius: 3),
            BoxShadow(color: _cLine, spreadRadius: 4.5),
          ],
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? _cBrown : _cCream,
        border: done ? null : Border.all(color: _cDotEmpty, width: 1.7),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// شريط الميزانية المدمج
// -----------------------------------------------------------------------------

class _BudgetStrip extends StatelessWidget {
  const _BudgetStrip({this.band, this.range});

  final String? band;
  final String? range;

  @override
  Widget build(BuildContext context) {
    final level = band ?? range;
    final sub = band != null ? range : null;
    if (level == null) return const SizedBox.shrink();

    Widget sep() => Container(
      width: 1,
      height: _s(context, 3.2, 11, 14),
      color: AppColors.border2,
      margin: EdgeInsets.symmetric(horizontal: _s(context, 1.8, 5, 8)),
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.symmetric(
        vertical: _s(context, 2.4, 7, 10),
        horizontal: _s(context, 3.4, 10, 15),
      ),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(_s(context, 3, 9, 13)),
        border: Border.all(color: _cLine),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'الميزانية',
            style: TextStyle(
              fontSize: _s(context, 2.7, 9, 11),
              height: 1.2,
              fontWeight: FontWeight.w500,
              color: _cSub,
            ),
          ),
          sep(),
          Flexible(
            child: Text(
              level,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: _s(context, 3.1, 10.5, 13),
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: _cOrange,
              ),
            ),
          ),
          if (sub != null) ...[
            sep(),
            Flexible(
              child: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: _s(context, 2.7, 9, 11),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: _cSub,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// كارت الخانتين — الأوض والصور، كل واحدة بتفتح شيت
// -----------------------------------------------------------------------------

class _CellsCard extends StatelessWidget {
  const _CellsCard({
    required this.rooms,
    required this.singleRoomValue,
    required this.photoCount,
    required this.onRooms,
    required this.onPhotos,
  });

  final List<Map<String, dynamic>> rooms;

  /// اسم أوضة الطلب المفرد — بيتعرض كنص في خانة «الأوض».
  final String singleRoomValue;
  final int photoCount;
  final VoidCallback onRooms;
  final VoidCallback onPhotos;

  @override
  Widget build(BuildContext context) {
    // المفرد = أوضة واحدة (صف أوضة واحد). rooms.isEmpty كانت بتتحسب مفرد،
    // وبعد ما المفرد بقى له صف أوضة بقى بيتعامل كأنه فرش كامل ويعرض «١»
    // بدل اسم الأوضة.
    final isSingle = rooms.length <= 1;
    final showPhotos = photoCount > 0;

    final gap = SizedBox(width: _s(context, 2.4, 7, 11));
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      padding: EdgeInsets.all(_s(context, 2.6, 8, 12)),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(_s(context, 4, 12, 18)),
        border: Border.all(color: _cLine),
      ),
      child: Row(
        children: [
          // «الأوض» بتظهر دايماً: اسم الأوضة في المفرد، والعدد في الكامل.
          Expanded(
            child: _Cell(
              label: 'الأوض',
              value: isSingle ? singleRoomValue : arDigits(rooms.length),
              onTap: onRooms,
            ),
          ),
          if (showPhotos) ...[
            gap,
            Expanded(
              child: _Cell(
                label: 'الصور',
                value: arDigits(photoCount),
                onTap: onPhotos,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_s(context, 3.4, 10, 14));
    return Material(
      color: _cCream,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: _s(context, 2.7, 8, 12),
            horizontal: _s(context, 1.6, 4, 7),
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: _cCardLine),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: _s(context, 2.4, 8, 10),
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: _cSub,
                ),
              ),
              SizedBox(height: _s(context, 1.4, 4, 7)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _s(context, 3.9, 12.5, 16),
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: _cInk,
                      ),
                    ),
                  ),
                  SizedBox(width: _s(context, 1.2, 3, 5)),
                  Icon(
                    Icons.chevron_left,
                    size: _s(context, 3, 10, 13),
                    color: _cOrange,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// شيت الأوض
// -----------------------------------------------------------------------------

class _Spec {
  const _Spec(this.label, this.value);

  final String label;
  final String value;
}

class _RoomsSheet extends StatefulWidget {
  const _RoomsSheet({
    required this.request,
    required this.rooms,
    required this.singleRoomName,
    required this.photos,
    required this.urls,
    required this.fieldRows,
  });

  final Map<String, dynamic> request;
  final List<Map<String, dynamic>> rooms;
  final String? singleRoomName;
  final List<RequestPhoto> photos;
  final Map<String, String> urls;
  final List<Map<String, dynamic>> fieldRows;

  @override
  State<_RoomsSheet> createState() => _RoomsSheetState();
}

class _RoomsSheetState extends State<_RoomsSheet> {
  int _tab = 0;

  bool get _multi => widget.rooms.length > 1;

  /// عدد الصفوف المعروضة في الشيت (ثابت لكل أوضة).
  int get _fieldCount {
    if (widget.rooms.isEmpty) return _singleSpecs.length;
    return widget.rooms.length * _roomSpecs(const <String, dynamic>{}).length;
  }

  int get _roomCount => widget.rooms.isEmpty ? 1 : widget.rooms.length;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final isSingle = widget.rooms.isEmpty;
    final activeSpecs = isSingle
        ? _singleSpecs
        : _roomSpecs(widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]);
    final activeName = isSingle
        ? (widget.singleRoomName ?? '')
        : ((widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]['name_ar']
                  as String?) ??
              'أوضة ${arDigits(_tab + 1)}');
    final activeNotes = isSingle
        ? ((widget.request['notes'] as String?) ?? '').trim()
        : (((widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]['notes']
                      as String?) ??
                  '')
              .trim());

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: _cSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              _SheetHandle(),
              _SheetHeader(
                title: isSingle ? 'تفاصيل الأوضة' : 'تفاصيل الأوض',
                subtitle: isSingle
                    ? 'أوضة واحدة · ${arDigits(_singleSpecs.length)} حقول'
                    : '${arDigits(_roomCount)} أوض · ${arDigits(_fieldCount)} حقل',
                onClose: () => Navigator.of(context).pop(),
              ),
              if (_multi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: _roomsSubGap),
                  child: _RoomsStrip(
                    rooms: <String>[
                      for (var i = 0; i < widget.rooms.length; i++)
                        (widget.rooms[i]['name_ar'] as String?) ??
                            'أوضة ${arDigits(i + 1)}',
                    ],
                    selected: _tab,
                    onSelected: (i) => setState(() => _tab = i),
                  ),
                ),
                const SizedBox(height: _roomsStripBottomGap),
              ] else
                const SizedBox(height: _roomsSubGap),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _cCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _cSoftLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'أوضة ${_twoDigits(_tab + 1)}',
                      style: TextStyle(
                        fontSize: _s(context, 2.4, 8.5, 10),
                        fontWeight: FontWeight.w700,
                        color: _cOrange,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      activeName,
                      style: TextStyle(
                        fontSize: _s(context, 4.9, 15, 20),
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: _cInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _FieldsGrid(rows: activeSpecs),
                    if (activeNotes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _SheetNote(text: activeNotes),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SheetCloseButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(height: height * 0.04),
            ],
          ),
        );
      },
    );
  }

  /// مواصفات الأوضة بترتيب ثابت — الفاضي بيظهر «لم يحددها».
  List<_Spec> _roomSpecs(Map<String, dynamic> room) {
    String str(Object? v) {
      final t = v?.toString().trim() ?? '';
      return t;
    }

    String fields() {
      final fields = room['fields'];
      if (fields is! Map || fields.isEmpty) return '';
      final parts = <String>[];
      fields.forEach((key, value) {
        if (value is Map) {
          final label = value['label'] ?? key;
          final cm = value['value_cm'];
          if (cm is num) parts.add('$label: ${arDigits(cm)} سم');
        }
      });
      return parts.join(' · ');
    }

    String needs() {
      final n = room['needs'];
      if (n is! List || n.isEmpty) return '';
      return n.join(' · ');
    }

    String kitchenList(String key) {
      final k = room['kitchen'];
      if (k is! Map) return '';
      final v = k[key];
      if (v is! List || v.isEmpty) return '';
      return v.join(' · ');
    }

    final chairs = room['chairs'];
    return <_Spec>[
      _Spec('المقاسات', fields()),
      _Spec('الطراز', str(room['style'])),
      _Spec('مستوى الخامات', _levelLabels[room['level']] ?? ''),
      _Spec('المهم بالنسبالك', needs()),
      _Spec('فتح الأبواب', str(room['doors'])),
      _Spec('التخزين', kitchenList('storage')),
      _Spec('الأجهزة الكهربائية', kitchenList('appliances')),
      _Spec('عدد الكراسي', chairs is num && chairs > 0 ? arDigits(chairs) : ''),
    ];
  }

  List<_Spec> get _singleSpecs {
    String fields() {
      if (widget.fieldRows.isEmpty) return '';
      final parts = <String>[];
      for (final row in widget.fieldRows) {
        final label = row['label_ar'] ?? row['field_key'] ?? '';
        final cm = row['value_cm'];
        parts.add('$label: ${cm is num ? arDigits(cm) : '—'} سم');
      }
      return parts.join(' · ');
    }

    String needs() {
      final n = widget.request['needs'];
      if (n is! List || n.isEmpty) return '';
      return n.join(' · ');
    }

    // الجاهزية بقت على الأوضة (request_rooms.place_ready)؛ قيمة الطلب
    // القديمة بتتقرا للطلبات اللي اتكتبت قبل الميجريشن بس.
    final rooms = widget.rooms;
    final roomReady = rooms.isEmpty ? null : rooms.first['place_ready'];
    final placeReady = roomReady is String && roomReady.isNotEmpty
        ? roomReady
        : widget.request['place_ready'];

    return <_Spec>[
      _Spec('المكان', switch (placeReady) {
        'ready' => 'جاهز للتصنيع',
        'finishing' => 'لسه تحت التشطيب',
        'under_construction' => 'تحت الإنشاء',
        'design_only' => 'تصميم بس',
        _ => '',
      }),
      _Spec('المقاسات', fields()),
      _Spec('الخامات', _levelLabels[widget.request['level']] ?? ''),
      _Spec('الاحتياجات', needs()),
    ];
  }

  String _twoDigits(int value) =>
      value < 10 ? '٠${arDigits(value)}' : arDigits(value);
}

// -----------------------------------------------------------------------------
// شيت الصور
// -----------------------------------------------------------------------------

class _PhotosSheet extends ConsumerStatefulWidget {
  const _PhotosSheet({
    required this.requestId,
    required this.rooms,
    required this.singleRoomName,
    required this.photos,
    required this.urls,
    required this.onChanged,
  });

  final String? requestId;
  final List<Map<String, dynamic>> rooms;
  final String? singleRoomName;
  final List<RequestPhoto> photos;
  final Map<String, String> urls;
  final void Function(List<RequestPhoto>) onChanged;

  @override
  ConsumerState<_PhotosSheet> createState() => _PhotosSheetState();
}

class _PhotosSheetState extends ConsumerState<_PhotosSheet> {
  static const double _photosChromeH = 282;

  final _picker = ImagePicker();
  late List<RequestPhoto> _photos;
  final Map<String, String> _urls = <String, String>{};
  int _tab = 0;
  int _page = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _urls.addAll(widget.urls);
  }

  bool get _multi => widget.rooms.length > 1;

  /// الفهارس المعروضة في التابات: أوض الطلب + أي أوضة زيادة فيها صور.
  List<int> get _tabIndexes {
    final out = <int>[];
    final roomCount = widget.rooms.isEmpty ? 1 : widget.rooms.length;
    for (var i = 0; i < roomCount; i++) {
      out.add(i);
    }
    for (final p in _photos) {
      if (p.roomIndex >= roomCount && !out.contains(p.roomIndex)) {
        out.add(p.roomIndex);
      }
    }
    out.sort();
    return out;
  }

  int get _activeIndex => _tabIndexes[_tab.clamp(0, _tabIndexes.length - 1)];

  List<RequestPhoto> get _activePhotos => _photosOf(_activeIndex);

  List<RequestPhoto> _photosOf(int roomIndex) => <RequestPhoto>[
    for (final p in _photos)
      if (p.roomIndex == roomIndex) p,
  ];

  String _roomLabel(int index) {
    if (widget.rooms.isEmpty) return widget.singleRoomName ?? '';
    if (index < widget.rooms.length) {
      return (widget.rooms[index]['name_ar'] as String?) ??
          'أوضة ${arDigits(index + 1)}';
    }
    return 'أخرى';
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final sheetH = screenH * 0.82;
    final isSingle = widget.rooms.isEmpty;
    final chrome = _photosChromeH - (isSingle ? 24 : 0);
    final photoH = (sheetH - chrome).clamp(200.0, screenH * 0.62);
    final photos = _activePhotos;
    final current = photos.isEmpty
        ? null
        : photos[_page.clamp(0, photos.length - 1)];
    final totalAll = _photos.length;
    final roomCount = widget.rooms.isEmpty
        ? 1
        : _photos.map((p) => p.roomIndex).toSet().length;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: _cSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              _SheetHandle(),
              _SheetHeader(
                title: 'صور طلبك',
                subtitle: widget.rooms.isEmpty
                    ? '${_photoCountWord(totalAll)} · قسم واحد'
                    : '${arDigits(totalAll)} صور في ${arDigits(roomCount)} أوض',
                onClose: () => Navigator.of(context).pop(),
              ),
              if (widget.requestId != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => context.push(
                      '/request/${widget.requestId}/expert-notes',
                    ),
                    icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
                    label: const Text('ملاحظات الخبير على صورك'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
              if (_multi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: _roomsSubGap),
                  child: _RoomsStrip(
                    rooms: <String>[for (final i in _tabIndexes) _roomLabel(i)],
                    selected: _tab,
                    onSelected: (i) => setState(() {
                      _tab = i;
                      _page = 0;
                    }),
                  ),
                ),
                const SizedBox(height: _roomsStripBottomGap),
              ] else if (_roomLabel(_activeIndex).isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: _roomsSubGap,
                    start: 20,
                    end: 20,
                  ),
                  child: Text(
                    _roomLabel(_activeIndex),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _s(context, 3.1, 10.5, 13),
                      fontWeight: FontWeight.w700,
                      color: _cBrown,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              // الصورة الكبيرة.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: photoH,
                    color: _cPhotoBg,
                    child: photos.isEmpty
                        ? const Center(
                            child: Text(
                              'مفيش صور في الأوضة دي',
                              style: TextStyle(color: _cSub),
                            ),
                          )
                        : PageView.builder(
                            itemCount: photos.length,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (context, i) {
                              final url = _urls[photos[i].id] ?? '';
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (url.isEmpty)
                                    const ColoredBox(color: _cPhotoBg)
                                  else
                                    Image.network(
                                      url,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(color: _cPhotoBg),
                                    ),
                                  if (photos.length > 1)
                                    PositionedDirectional(
                                      start: 12,
                                      bottom: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.ink.withValues(
                                            alpha: 0.55,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          '${arDigits(_page + 1)} من ${arDigits(photos.length)}',
                                          style: TextStyle(
                                            fontSize: _s(context, 2.4, 8, 10),
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // شريط المصغرات + مربع الإضافة.
              SizedBox(
                height: _s(context, 9.8, 32, 42),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (var i = 0; i < photos.length; i++) ...[
                      _Thumb(
                        url: _urls[photos[i].id] ?? '',
                        selected: i == _page,
                        onTap: () => setState(() => _page = i),
                      ),
                      const SizedBox(width: 8),
                    ],
                    _AddThumb(onTap: _busy ? null : _addPhotos),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // الزرارين.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    if (current != null)
                      Expanded(
                        child: _SheetAction(
                          label: 'احذف الصورة',
                          filled: false,
                          enabled: !_busy,
                          onTap: _deleteCurrent,
                        ),
                      ),
                    if (current != null) const SizedBox(width: 10),
                    Expanded(
                      child: _SheetAction(
                        label: 'أضف صور',
                        filled: true,
                        enabled: !_busy,
                        onTap: _addPhotos,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'اسحب لتقلّب · واضغط على الصورة الصغيرة للانتقال',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: context.sizes.f(10), color: _cHint),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  String _photoCountWord(int n) {
    if (n == 1) return 'صورة واحدة';
    if (n == 2) return 'صورتان';
    if (n <= 10) return '${arDigits(n)} صور';
    return '${arDigits(n)} صورة';
  }

  /// كارت التأكيد المشترك: أيقونة دائرية فوق + عنوان وسطر + زرارين.
  Widget _confirmCard(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required Color actionBg,
    required Color actionFg,
    required String title,
    required String body,
    required String confirmLabel,
    Widget? preview,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: cs.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 21, color: iconFg),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sizes.f(15.5),
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sizes.f(12),
                  height: 1.6,
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 88, height: 88, child: preview),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _dialogButton(
                      context,
                      label: 'إلغاء',
                      bg: cs.surfaceContainerHighest,
                      fg: cs.onSurfaceVariant,
                      onTap: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dialogButton(
                      context,
                      label: confirmLabel,
                      bg: actionBg,
                      fg: actionFg,
                      onTap: () => Navigator.pop(context, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dialogButton(
    BuildContext context, {
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.sizes.f(13),
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    final id = widget.requestId;
    if (id == null) return;
    try {
      final repo = ref.read(requestRepositoryProvider);
      final updated = await repo.fetchPhotos(id);
      widget.onChanged(updated);
      if (!mounted) return;
      // حدّث القايمة المحلية وعناوين الصور الجديدة.
      setState(() {
        _photos = updated;
        _page = _page.clamp(0, updated.isEmpty ? 0 : updated.length - 1);
      });
      await _ensureLocalUrls(updated);
    } catch (e) {
      logError('request_overview._refresh', e);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('حصلت مشكلة — جرّب تاني')));
      }
    }
  }

  Future<void> _ensureLocalUrls(List<RequestPhoto> photos) async {
    final repo = ref.read(catalogRepositoryProvider);
    var changed = false;
    for (final p in photos) {
      if (_urls.containsKey(p.id)) continue;
      try {
        _urls[p.id] = await repo.signedUrl('request-media', p.storagePath);
      } catch (e) {
        logError('request_overview._ensureLocalUrls', e);
        _urls[p.id] = '';
      }
      changed = true;
    }
    if (changed && mounted) setState(() {});
  }

  Future<void> _addPhotos() async {
    final id = widget.requestId;
    if (id == null || _busy) return;
    setState(() => _busy = true);
    try {
      // نفس حد الكاميرا: ٨ صور للطلب.
      const maxPhotos = 8;
      final remaining = maxPhotos - _photos.length;
      if (remaining <= 0) {
        showAppToast(context, 'الحد ٨ صور للطلب');
        setState(() => _busy = false);
        return;
      }
      final picked = (await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 2000,
      ))
          .take(remaining)
          .toList();
      if (picked.isEmpty || !mounted) return;
      final roomName = _roomLabel(_activeIndex);
      final body = roomName.isEmpty
          ? 'ستضاف إلى صور الطلب.'
          : 'ستضاف إلى صور $roomName.';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final cs = Theme.of(dialogContext).colorScheme;
          final single = picked.length == 1;
          return _confirmCard(
            dialogContext,
            icon: Icons.add,
            iconBg: cs.primaryContainer,
            iconFg: cs.onPrimaryContainer,
            actionBg: cs.primary,
            actionFg: cs.onPrimary,
            title: single
                ? 'إضافة الصورة'
                : 'إضافة ${arDigits(picked.length)} صور',
            body: body,
            confirmLabel: 'إضافة',
            preview: single
                ? Image.file(
                    File(picked.first.path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )
                : null,
          );
        },
      );
      if (confirmed != true || !mounted) return;
      final repo = ref.read(requestRepositoryProvider);
      for (final x in picked) {
        final bytes = await x.readAsBytes();
        final ext = x.name.contains('.') ? x.name.split('.').last : 'jpg';
        await repo.addPhoto(
          requestId: id,
          bytes: bytes,
          roomIndex: _activeIndex,
          contentType: _mimeOf(ext),
          ext: ext,
        );
      }
      await _refresh();
    } catch (e) {
      logError('request_overview._addPhotos', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نرفع الصور — جرّب تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteCurrent() async {
    final id = widget.requestId;
    final photos = _activePhotos;
    if (id == null || _busy || photos.isEmpty) return;
    final target = photos[_page.clamp(0, photos.length - 1)];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final cs = Theme.of(dialogContext).colorScheme;
        return _confirmCard(
          dialogContext,
          icon: Icons.delete_outline,
          iconBg: cs.errorContainer,
          iconFg: cs.onErrorContainer,
          actionBg: cs.error,
          actionFg: cs.onError,
          title: 'حذف الصورة',
          body: 'سيتم حذف الصورة من الطلب نهائيًا.',
          confirmLabel: 'حذف',
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(target);
      await _refresh();
    } catch (e) {
      logError('request_overview._deleteCurrent', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نمسح الصورة — جرّب تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _mimeOf(String ext) => switch (ext.toLowerCase()) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' || 'heif' => 'image/heic',
    _ => 'image/jpeg',
  };
}

// -----------------------------------------------------------------------------
// قطع مشتركة للشيتات
// -----------------------------------------------------------------------------

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: _s(context, 9.4, 30, 40),
        height: 4,
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        decoration: BoxDecoration(
          color: _cHandle,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: _s(context, 4, 13.5, 16.5),
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: _cInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: _s(context, 2.4, 8.5, 10),
                    height: 1.2,
                    color: _cSub,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: _s(context, 8.4, 26, 32),
              height: _s(context, 8.4, 26, 32),
              decoration: const BoxDecoration(
                color: _cClose,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: _cBrown),
            ),
          ),
        ],
      ),
    );
  }
}

/// أيقونة الأوضة من نفس ماب أقسام التطبيق — «house» لأي أوضة ملهاش أيقونة.
String _roomIcon(String name) {
  for (final s in omranSections) {
    if (s.title == name) return s.icon;
  }
  return OmranIcons.house;
}

/// شريط الأوض: بطاقة لكل أوضة — أيقونة فوق والاسم تحتها. المختار غامق
/// بالكامل، واللي بعده بيتلاشى عند الطرف (قناع شفافية مش لون).
class _RoomsStrip extends StatefulWidget {
  const _RoomsStrip({
    required this.rooms,
    required this.selected,
    required this.onSelected,
  });

  final List<String> rooms;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  State<_RoomsStrip> createState() => _RoomsStripState();
}

class _RoomsStripState extends State<_RoomsStrip> {
  static const double _padH = 20;
  static const double _cardWidth = 76;
  static const double _cardHeight = 66;
  static const double _cardGap = 10;
  static const double _cardRadius = 14;
  static const double _iconSize = 20;
  static const int _visibleCards = 4;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final labelSize = (width * 0.0255).clamp(9.0, 10.5);
    // الاتجاه بيتحل هنا لأن shaderCallback مفيهوش Directionality.
    final textDirection = Directionality.of(context);

    final list = ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: _padH),
      itemCount: widget.rooms.length,
      separatorBuilder: (_, __) => const SizedBox(width: _cardGap),
      itemBuilder: (context, i) => _card(cs, i, labelSize),
    );

    return SizedBox(
      height: _cardHeight,
      child: widget.rooms.length > _visibleCards
          ? ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                begin: AlignmentDirectional.centerStart.resolve(textDirection),
                end: AlignmentDirectional.centerEnd.resolve(textDirection),
                colors: const [Colors.white, Colors.white, Colors.transparent],
                stops: const [0.0, 0.86, 1.0],
              ).createShader(rect),
              child: list,
            )
          : list,
    );
  }

  Widget _card(ColorScheme cs, int i, double labelSize) {
    final selected = i == widget.selected;
    final radius = BorderRadius.circular(_cardRadius);
    return SizedBox(
      width: _cardWidth,
      child: Material(
        color: selected ? cs.primary : cs.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => widget.onSelected(i),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? cs.primary : cs.outlineVariant,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(
                  _roomIcon(widget.rooms[i]),
                  size: _iconSize,
                  color: selected ? cs.onPrimary : cs.onSurfaceVariant,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    widget.rooms[i],
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: labelSize,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? cs.onPrimary : cs.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شبكة الحقول: عمودين، والقيمة الطويلة بتاخد سطر لوحدها.
class _FieldsGrid extends StatelessWidget {
  const _FieldsGrid({required this.rows});

  final List<_Spec> rows;

  static const int _wideValue = 26;

  @override
  Widget build(BuildContext context) {
    final specs = <_Spec>[
      for (final r in rows)
        _Spec(r.label, r.value.isEmpty ? 'لم يحددها' : r.value),
    ];
    final lines = <List<_Spec>>[];
    var pending = <_Spec>[];
    for (final row in specs) {
      if (row.value.length > _wideValue) {
        if (pending.isNotEmpty) {
          lines.add(pending);
          pending = <_Spec>[];
        }
        lines.add(<_Spec>[row]);
      } else {
        pending.add(row);
        if (pending.length == 2) {
          lines.add(pending);
          pending = <_Spec>[];
        }
      }
    }
    if (pending.isNotEmpty) lines.add(pending);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in lines)
          Container(
            padding: const EdgeInsets.only(top: 9, bottom: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _cRowLine)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < line.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(child: _cell(context, line[i])),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, _Spec spec) {
    final empty = spec.value == 'لم يحددها';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          spec.label,
          style: TextStyle(
            fontSize: _s(context, 2.4, 8.5, 10),
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: _cSub,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          spec.value,
          style: TextStyle(
            fontSize: _s(context, 3.1, 10.5, 13),
            height: 1.55,
            fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
            color: empty ? _cFaint : _cInk,
          ),
        ),
      ],
    );
  }
}

class _SheetNote extends StatelessWidget {
  const _SheetNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: _cStrip,
        borderRadius: BorderRadius.circular(_s(context, 3, 9, 13)),
        border: Border.all(color: _cLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ملاحظتك',
            style: TextStyle(
              fontSize: _s(context, 2.4, 8.5, 10),
              fontWeight: FontWeight.w700,
              color: _cOrange,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: _s(context, 3, 10, 12.5),
              height: 1.7,
              color: _cInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_s(context, 3.4, 10, 14));
    return Material(
      color: AppColors.paper,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          height: _s(context, 11.4, 40, 46),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: _cCardLine),
          ),
          child: Text(
            'اقفل',
            style: TextStyle(
              fontSize: _s(context, 3.2, 11, 13.5),
              fontWeight: FontWeight.w700,
              color: _cBrown,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.label,
    required this.filled,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_s(context, 3.4, 10, 14));
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: filled ? _cInk : AppColors.paper,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: Container(
            height: _s(context, 11, 38, 46),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: filled ? null : Border.all(color: _cCardLine),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: _s(context, 3.1, 10.5, 13),
                fontWeight: FontWeight.w700,
                color: filled ? _cStrip : _cOrange,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = _s(context, 9.8, 32, 42);
    final radius = BorderRadius.circular(_s(context, 2.6, 9, 13));
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: selected ? _cOrange : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: url.isEmpty
              ? const ColoredBox(color: _cPhotoBg)
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: _cPhotoBg),
                ),
        ),
      ),
    );
  }
}

class _AddThumb extends StatelessWidget {
  const _AddThumb({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = _s(context, 9.8, 32, 42);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_s(context, 2.6, 9, 13)),
          border: Border.all(color: _cThumbLine, width: 1.5),
        ),
        child: const CustomPaint(painter: _DashedBorderPainter()),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _cThumbLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    // حد متقطع تقريبي: شرائح قصيرة على محيط المستطيل.
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 9;
      }
    }
    // علامة الزائد.
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawLine(c - const Offset(6, 0), c + const Offset(6, 0), paint);
    canvas.drawLine(c - const Offset(0, 6), c + const Offset(0, 6), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
