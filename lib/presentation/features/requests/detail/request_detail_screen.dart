// متابعة الطلب
// Replaces the old detail screen. Four stops, no percentages.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatters.dart';
import '../../../../core/app_error_reporter.dart';
import '../../../../core/request_cancel.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../data/realtime_db_tick.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_confirm_dialog.dart';
import '../../../../widgets/app_feedback.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_skeleton.dart';
import '../../new_request/journey_steps.dart';
import 'request_overview.dart';
import '../../../../core/error_log.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';

class RequestDetailScreen extends ConsumerStatefulWidget {
  const RequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends ConsumerState<RequestDetailScreen> {
  Map<String, dynamic>? _request;
  List<RequestPhoto> _photos = const <RequestPhoto>[];
  List<Map<String, dynamic>> _fieldRows = const <Map<String, dynamic>>[];
  final Map<String, String> _urls = <String, String>{};
  bool _loading = true;
  bool _offline = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l10n = AppLocalizations.of(context);
    try {
      final request = await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      // الصور والمقاسات بتتفشل لوحدها من غير ما تكسر الصفحة كلها.
      List<RequestPhoto> photos = const <RequestPhoto>[];
      List<Map<String, dynamic>> fieldRows = const <Map<String, dynamic>>[];
      final urls = <String, String>{};
      try {
        final repo = ref.read(requestRepositoryProvider);
        // الصور والمقاسات بالتوازي: كل واحد كان بيستنى اللي قبله، فالصفحة
        // كانت بتدفع تلات لفّات شبكة قبل ما تعرض أي حاجة.
        final extra = await Future.wait<Object?>([
          repo.fetchPhotos(widget.requestId).catchError((Object e) {
            logError('request_detail_screen.photos', e);
            return const <RequestPhoto>[];
          }),
          repo.fetchFieldValues(widget.requestId).catchError((Object e) {
            logError('request_detail_screen.fields', e);
            return const <Map<String, dynamic>>[];
          }),
        ]);
        photos = (extra[0] as List).cast<RequestPhoto>();
        fieldRows = (extra[1] as List).cast<Map<String, dynamic>>();
        // كل الصور في نداء واحد متوازي، مش صورة ورا صورة.
        final signed = await ref
            .read(catalogRepositoryProvider)
            .signedUrls('request-media', <String>[
          for (final p in photos) p.storagePath,
        ]);
        for (final p in photos) {
          urls[p.id] = signed[p.storagePath] ?? '';
        }
      } catch (e) {
        logError('request_detail_screen._load', e);
        photos = const <RequestPhoto>[];
        fieldRows = const <Map<String, dynamic>>[];
        urls.clear();
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _photos = photos;
        _fieldRows = fieldRows;
        _urls
          ..clear()
          ..addAll(urls);
        _loading = false;
        _offline = false;
        // نجاح التحميل بيمسح أي بانر خطأ قديم.
        _error = null;
      });
    } catch (e) {
      // الخطأ بيتسجل بمكانه (الشاشة + العملية + الكود) والعميل بيشوف
      // الرسالة العربية بس.
      AppErrorReporter.instance.report(
        screen: 'request_detail_screen',
        operation: 'load_request',
        error: e,
      );
      if (mounted) {
        setState(() {
          _loading = false;
          // البانر بيظهر بس لما مفيش حاجة معروضة. لو الطلب متحمّل قبل كده
          // وفشل تحديث في الخلفية، العميل بيكمل على اللي في إيده.
          if (_request == null) _error = l10n.weCouldnTLoad;
        });
      }
    }
  }

  String get _orderNumber {
    // نفس مرجع الإيصال: requests.order_number (OM-XXXXXX)، والـuuid
    // احتياطي لحد ما الطلب يتحمّل.
    final orderNumber = (_request?['order_number'] as String?)?.trim();
    if (orderNumber != null && orderNumber.isNotEmpty) return orderNumber;
    return orderRef(widget.requestId);
  }

  String _statusLabel(AppLocalizations l10n) => switch (_request?['status']) {
        'draft' => l10n.draft,
        'submitted' => l10n.sent,
        'in_review' => l10n.underTechnicalReview,
        'awaiting_customer' => l10n.weNeedSmallClarification,
        'quoted' => l10n.quoteIsReady,
        'negotiating' => l10n.underNegotiation,
        'verification_requested' => l10n.beingVerified,
        'awaiting_contract' => l10n.awaitingContract,
        'rejected' => l10n.needsChanges,
        'contracted' => l10n.contracted2,
        'in_production' => l10n.production,
        'ready_for_delivery' => l10n.readyDelivery,
        'delivered' => l10n.delivered2,
        'closed' => l10n.closed2,
        'cancelled' => l10n.cancelled,
        _ => l10n.progress,
      };

  /// الإلغاء بيظهر بس في الحالات اللي cancel_request بيقبلها (مسودة، أو طلب
  /// لسه ما اتعاقدش). القواعد نفسها اللي الخادم بيفرضها.
  RequestCancelAction get _cancelAction => cancelActionFor(
        status: _request?['status'] as String? ?? 'draft',
        draft: _request?['draft'] == true,
      );

  /// إلغاء الطلب: حوار تأكيد بمكوّنات التطبيق، وبعدها إعادة تحميل.
  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    final action = _cancelAction;
    if (action == RequestCancelAction.none) return;
    final isDraft = action == RequestCancelAction.discardDraft;
    final ok = await showAppConfirmDialog(
      context,
      title: isDraft ? l10n.discardThisDraft : l10n.cancelThisRequest,
      message: isDraft
          ? l10n.draftWillBeRemoved
          : l10n.requestWillBeCancelled,
      confirmLabel: isDraft ? l10n.discardDraft : l10n.cancelRequest,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(requestRepositoryProvider)
          .cancelRequest(widget.requestId);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      showOmranToast(context, isDraft ? l10n.draftDiscarded : l10n.requestCancelled);
    } catch (e) {
      logError('request_detail_screen._cancel', e);
      if (!mounted) return;
      setState(() => _error = cancelErrorMessage(
            e,
            isArabic: AppLocalizations.of(context).localeName != 'en',
          ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // لايف: أي تغيير في طلبات/عروض/دفعات/مراحل بيعيد تحميل الشاشة في
    // مكانها — من غير ما العميل يقفل ويفتح تاني.
    ref.listen(realtimeTickProvider(DbTickKind.orders), (_, __) => _load());
    // الشاشة بتعرض حالة الدفع والمدفوع، فدفعة جديدة لازم تعيد تحميلها.
    ref.listen(realtimeTickProvider(DbTickKind.money), (_, __) => _load());
    return AppFlowScaffold(
      title: l10n.followRequest,
      onRefresh: _load,
      steps: journeyPlan.bar,
      step: 1,
      showProgress: false,
      onBack: () => context.go('/requests'),
      banner: _offline
          ? OmranBanner(
              message: l10n.offlineShowingLastSaved,
              tone: OmranBannerTone.warning,
              icon: Icons.wifi_off_outlined,
            )
          : _error == null || _request == null
              ? null
              : OmranBanner(
                  // الكود للسجل بس؛ العميل مش هيعرف يعمل بيه حاجة.
                  message: _error!,
                  tone: OmranBannerTone.danger,
                  icon: Icons.error_outline,
                  actionLabel: l10n.retry,
                  onAction: () {
                    setState(() {
                      _error = null;
                    });
                    _load();
                  },
                ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : _request == null
              // فشل تحميل ≠ طلب مش موجود. لو فيه خطأ بنقول فشل تحميل
              // وإعادة محاولة، ومابنقولش للعميل إن طلبه مش موجود.
              ? (_error != null
                  ? AppErrorState(
                      title: l10n.weCouldnTLoad2,
                      message: _error,
                      onRetry: () {
                        setState(() {
                          _error = null;
                        });
                        _load();
                      },
                    )
                  : AppEmptyState(
                      title: l10n.noRequestHere,
                      message: l10n.thisRequestDoesnT,
                      actionLabel: l10n.backMyRequests,
                      onAction: () => context.go('/requests'),
                    ))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // مسودة: بابها الوحيد إنها تترجع للخطوة اللي وقفت عندها.
                    if (_request?['draft'] == true) ...[
                      AppButton(
                        label: l10n.continueRequestWhereLeft,
                        onPressed: () => context.push(resumeRouteFor(_request!)),
                      ),
                      const SizedBox(height: AppSpace.x4),
                    ],
                    RequestOverview(
                      request: _request!,
                      orderNumber: _orderNumber,
                      statusLabel:
                          _request?['status'] == 'awaiting_customer'
                              ? '${_statusLabel(l10n)} — ${l10n.tapToReply}'
                              : _statusLabel(l10n),
                      photos: _photos,
                      urls: _urls,
                      fieldRows: _fieldRows,
                      onStatusTap:
                          _request?['status'] == 'awaiting_customer'
                              ? () => context.push(
                                    '/order/${widget.requestId}/review',
                                  )
                              : null,
                    ),
                    // الإلغاء: مسودة أو طلب لسه ما اتعاقدش — بحوار تأكيد،
                    // ونفس مكوّنات الشاشة.
                    if (_cancelAction != RequestCancelAction.none) ...[
                      const SizedBox(height: AppSpace.x4),
                      AppButtonSecondary(
                        label: _cancelAction == RequestCancelAction.discardDraft
                            ? l10n.discardDraft2
                            : l10n.cancelRequest2,
                        onPressed: _busy ? null : _cancel,
                      ),
                    ],
                  ],
                ),
    );
  }
}
