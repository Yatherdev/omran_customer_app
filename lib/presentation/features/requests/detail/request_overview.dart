import 'dart:io';
import '../../../../core/count_forms.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/app_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/error_log.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/journey_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../widgets/app_icons.dart';
import '../../../../widgets/app_sections.dart';
import '../../../../widgets/app_button.dart';
import '../../new_request/section_content.dart';
import '../../../../core/formatters.dart';
import '../../payment/payment_data.dart';
import 'payments_entry_row.dart';
import 'inspection/inspection_card.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/omran_dialogs.dart';
import 'photo_sheet_view.dart';
import 'photos_kind_tabs.dart';
import 'request_overview_steps.dart';

part 'request_overview_cards.dart';
part 'request_overview_rooms_sheet.dart';
part 'request_overview_photos_sheet.dart';
part 'request_overview_sheet_widgets.dart';

/// اسم مستوى الخامات باللغة اللي العميل شايفها.
String levelLabelFor(AppLocalizations l10n, Object? dbValue) =>
    switch (dbValue) {
      'economy' => l10n.levelEconomy,
      'balanced' => l10n.levelBalanced,
      'premium' => l10n.levelPremium,
      'recommend' => l10n.levelRecommend,
      _ => '',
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

  String? _rangeLabel(AppLocalizations l10n, AppFormats formats) {
    final min = widget.request['budget_min'];
    final max = widget.request['budget_max'];
    if (min is num && max is num) {
      return l10n.budgetFromTo(
          formats.groupedDigits(min), formats.groupedDigits(max));
    }
    if (min is num) return l10n.budgetFrom(formats.groupedDigits(min));
    if (max is num) return l10n.budgetUpTo(formats.groupedDigits(max));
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

  String _singleRoomValue(AppLocalizations l10n) =>
      _singleRoomName ?? l10n.roomGeneric;

  void _openStage(int index) {
    final id = _requestId;
    if (id == null) return;
    switch (index) {
      case 1:
        context.push('/order/$id/review');
      case 2:
        final hasQuote = ref.read(orderJourneyProvider(id)).valueOrNull?['has_quote'];
        if (hasQuote == false) {
          showOmranToast(
              context, AppLocalizations.of(context).noQuoteYet);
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
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    final rooms = _rooms;
    final band = _bandLabel;
    final range = _rangeLabel(l10n, formats);
    final hasBudget = band != null || range != null;
    final hasCells = true;
    final requestId = _requestId;
    final reviewData = requestId == null
        ? null
        : ref.watch(orderReviewProvider(requestId)).valueOrNull;
    final journey = requestId == null
        ? null
        : ref.watch(orderJourneyProvider(requestId)).valueOrNull;
    final stepState = overviewStepState(widget.request, journey);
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
              borderRadius: BorderRadius.circular(AppRadius.banner),
              child: Container(
                padding: const EdgeInsets.all(AppSpace.s13),
                decoration: BoxDecoration(
                  color: AppColors.warmBg,
                  borderRadius: BorderRadius.circular(AppRadius.banner),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.payments_outlined,
                        size: AppIconSize.base, color: AppColors.warm),
                    const SizedBox(width: AppSpace.s9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).duePaymentBanner,
                            style: AppText.of(context).caption.copyWith(color: AppColors.warm),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            AppLocalizations.of(context).duePaymentAction(
                              AppFormats.of(AppLocalizations.of(context).localeName)
                                  .egp(due.totalEgp),
                            ),
                            style: AppText.of(context).caption.copyWith(color: AppColors.warm),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        size: AppIconSize.base, color: AppColors.warm),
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
                      ? AppLocalizations.of(context).rejectedBanner
                      : AppLocalizations.of(context).rejectedBannerReason(reason),
                  tone: OmranBannerTone.warning,
                  iconPaths: OmranIcons.alert,
                ),
                const SizedBox(height: AppSpace.x3),
                AppButton(
                  label: AppLocalizations.of(context).editAndResend,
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
                  AppLocalizations.of(context)
                      .requestNumberLine(ltrIsolate(widget.orderNumber)),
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
            statusFor: (i) =>
                i == 1 ? overviewReviewHint(reviewData, l10n) : null,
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
              AppLocalizations.of(context).yourRequestDetails,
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
              singleRoomValue: _singleRoomValue(l10n),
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
        singleRoomName: _singleRoomValue(AppLocalizations.of(context)),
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
        singleRoomName: _singleRoomValue(AppLocalizations.of(context)),
        photos: _photos,
        urls: _urls,
        onChanged: _onPhotosChanged,
      ),
    );
  }
}
