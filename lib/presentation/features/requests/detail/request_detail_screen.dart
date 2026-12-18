// متابعة الطلب
// Replaces the old detail screen. Four stops, no percentages, and the expert's
// question in the same screen when there is one.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatters.dart';
import '../../../../core/app_error_reporter.dart';
import '../../../../core/app_failure.dart';
import '../../../../core/request_cancel.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/journey_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../data/realtime_db_tick.dart';
import '../../../../widgets/app_banner.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_confirm_dialog.dart';
import '../../../../widgets/app_empty_state.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_skeleton.dart';
import '../../request/journey_steps.dart';
import 'request_overview.dart';
import '../../../../core/error_log.dart';
import '../../../navigation/app_nav.dart';
import '../../../../core/theme/theme.dart';

class RequestDetailScreen extends ConsumerStatefulWidget {
  const RequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends ConsumerState<RequestDetailScreen> {
  Map<String, dynamic>? _request;
  Map<String, dynamic>? _journey;
  List<RequestPhoto> _photos = const <RequestPhoto>[];
  List<Map<String, dynamic>> _fieldRows = const <Map<String, dynamic>>[];
  final Map<String, String> _urls = <String, String>{};
  bool _loading = true;
  bool _offline = false;
  bool _openingChat = false;
  bool _busy = false;
  String? _error;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final request = await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      // الصور والمقاسات بتتفشل لوحدها من غير ما تكسر الصفحة كلها.
      List<RequestPhoto> photos = const <RequestPhoto>[];
      List<Map<String, dynamic>> fieldRows = const <Map<String, dynamic>>[];
      final urls = <String, String>{};
      try {
        final repo = ref.read(requestRepositoryProvider);
        photos = await repo.fetchPhotos(widget.requestId);
        fieldRows = await repo.fetchFieldValues(widget.requestId);
        for (final p in photos) {
          urls[p.id] = await ref
              .read(catalogRepositoryProvider)
              .signedUrl('request-media', p.storagePath);
        }
      } catch (e) {
        logError('request_detail_screen._load', e);
        photos = const <RequestPhoto>[];
        fieldRows = const <Map<String, dynamic>>[];
        urls.clear();
      }
      Map<String, dynamic>? journey;
      try {
        journey = await ref.read(journeyRepositoryProvider).journey(widget.requestId);
      } catch (e) {
        logError('request_detail_screen._load', e);
        journey = null; // the journey view is optional for this screen
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _journey = journey;
        _photos = photos;
        _fieldRows = fieldRows;
        _urls
          ..clear()
          ..addAll(urls);
        _loading = false;
        _offline = false;
      });
    } catch (e) {
      // الخطأ بيتسجل بمكانه (الشاشة + العملية + الكود) والعميل بيشوف
      // رسالة عربية + كود مختصر بس.
      final failure = AppErrorReporter.instance.report(
        screen: 'request_detail_screen',
        operation: 'load_request',
        error: e,
      );
      if (mounted) {
        setState(() {
          _loading = false;
          _failure = failure;
          _error = 'مش قادرين نحمّل طلبك';
        });
      }
    }
  }

  /// فتح محادثة الطلب بالمعرّف الصح (conversation id) مش بمعرّف الطلب.
  /// قبل كده كان بيتبعت `/chat/<requestId>` والشاشة كانت بتفتح فاضية.
  Future<void> _openChat() async {
    if (_openingChat) return;
    setState(() => _openingChat = true);
    await openRequestChat(
      context,
      ref,
      widget.requestId,
      screen: 'request_detail_screen',
    );
    if (mounted) setState(() => _openingChat = false);
  }

  String get _orderNumber {
    // نفس مرجع الإيصال: requests.order_number (OM-XXXXXX)، والـuuid
    // احتياطي لحد ما الطلب يتحمّل.
    final orderNumber = (_request?['order_number'] as String?)?.trim();
    if (orderNumber != null && orderNumber.isNotEmpty) return orderNumber;
    return orderRef(widget.requestId);
  }

  String get _statusLabel => switch (_request?['status']) {
        'draft' => 'مسودة',
        'submitted' => 'تم الإرسال',
        'in_review' => 'جاري المراجعة الفنية',
        'awaiting_customer' => 'نحتاج توضيح بسيط',
        'quoted' => 'عرض السعر جاهز',
        'negotiating' => 'تحت التفاوض',
        'contracted' => 'اتعاقدنا',
        'in_production' => 'في التصنيع',
        'ready_for_delivery' => 'جاهز للتسليم',
        'delivered' => 'اتسلّم',
        'closed' => 'مقفول',
        'cancelled' => 'ملغي',
        _ => 'قيد المتابعة',
      };

  /// الإلغاء بيظهر بس في الحالات اللي cancel_request بيقبلها (مسودة، أو طلب
  /// لسه ما اتعاقدش). القواعد نفسها اللي الخادم بيفرضها.
  RequestCancelAction get _cancelAction => cancelActionFor(
        status: _request?['status'] as String? ?? 'draft',
        draft: _request?['draft'] == true,
      );

  /// مداخل المراحل اللي ليها شاشة جاهزة ومش موصولة بأي زرار:
  /// «الطلب زي ما استلمته» بعد التعاقد، و«الاستلام والتقييم والضمان» من
  /// لحظة ما الطلب يبقى جاهز للتسليم. الشكل: نفس أزرار الشاشة الموجودة.
  List<Widget> _entries(BuildContext context) {
    final id = widget.requestId;
    final status = _request?['status'] as String?;
    final contracted = status == 'contracted' ||
        status == 'in_production' ||
        status == 'ready_for_delivery' ||
        status == 'delivered' ||
        status == 'closed';
    final canDeliver = status == 'ready_for_delivery' ||
        status == 'delivered' ||
        status == 'closed';
    final rows = <Widget>[
      if (contracted)
        AppButtonSecondary(
          label: 'الطلب زي ما استلمته',
          onPressed: () => context.push('/order/$id/receipt'),
        ),
      if (canDeliver)
        AppButton(
          label: 'الاستلام والتقييم والضمان',
          onPressed: () => context.push('/request/$id/delivery'),
        ),
    ];
    if (rows.isEmpty) return const <Widget>[];
    return <Widget>[
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: AppSpace.x3),
        rows[i],
      ],
    ];
  }

  /// إلغاء الطلب: حوار تأكيد بمكوّنات التطبيق، وبعدها إعادة تحميل.
  Future<void> _cancel() async {
    final action = _cancelAction;
    if (action == RequestCancelAction.none) return;
    final isDraft = action == RequestCancelAction.discardDraft;
    final ok = await showAppConfirmDialog(
      context,
      title: isDraft ? 'تلغي المسودة؟' : 'تلغي الطلب؟',
      message: isDraft
          ? 'المسودة هتتشال من «المسودات» ومش هتكمل. الصور اللي رفعتها هتفضل عندنا.'
          : 'الطلب هيتلغي ومش هنكمل عليه. تقدر تبدأ طلب جديد في أي وقت.',
      confirmLabel: isDraft ? 'الغي المسودة' : 'الغي الطلب',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(requestRepositoryProvider)
          .cancelRequest(widget.requestId, wasDraft: isDraft);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isDraft ? 'المسودة اتلغت' : 'الطلب اتلغى')),
      );
    } catch (e) {
      logError('request_detail_screen._cancel', e);
      if (!mounted) return;
      setState(() => _error = cancelErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // لايف: أي تغيير في طلبات/عروض/دفعات/مراحل بيعيد تحميل الشاشة في
    // مكانها — من غير ما العميل يقفل ويفتح تاني.
    ref.listen(realtimeDbTickProvider, (_, __) => _load());
    final question = _journey?['customer_question'] as String?;
    final entries = _entries(context);
    return AppFlowScaffold(
      title: 'متابعة الطلب',
      steps: emptyJourneyPlan.bar,
      step: 1,
      showProgress: false,
      onBack: () => context.go('/requests'),
      banner: _offline
          ? const AppBanner(
              message: 'مش متصل — ببنعرض آخر حاجة محفوظة',
              tone: AppBannerTone.warning,
              icon: Icons.wifi_off_outlined,
            )
          : _error == null
              ? null
              : AppBanner(
                  message: _failure == null
                      ? _error!
                      : '${_error!} · كود: ${_failure!.code}',
                  tone: AppBannerTone.danger,
                  icon: Icons.error_outline,
                  actionLabel: 'جرّب تاني',
                  onAction: () {
                    setState(() {
                      _error = null;
                      _failure = null;
                    });
                    _load();
                  },
                ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : _request == null
              ? AppEmptyState(
                  title: 'مفيش طلب هنا',
                  message: 'الطلب ده مش موجود أو مش بتاعك.',
                  actionLabel: 'رجوع لطلباتي',
                  onAction: () => context.go('/requests'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // مسودة: بابها الوحيد إنها تترجع للخطوة اللي وقفت عندها.
                    if (_request?['draft'] == true) ...[
                      AppButton(
                        label: 'كمّل طلبك من حيث ما وقفت',
                        onPressed: () => context.push(resumeRouteFor(_request!)),
                      ),
                      const SizedBox(height: AppSpace.x4),
                    ],
                    RequestOverview(
                      request: _request!,
                      orderNumber: _orderNumber,
                      statusLabel:
                          _request?['status'] == 'awaiting_customer'
                              ? '$_statusLabel — اضغط للرد'
                              : _statusLabel,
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
                    if (entries.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.x4),
                      ...entries,
                    ],
                    // الإلغاء: مسودة أو طلب لسه ما اتعاقدش — بحوار تأكيد،
                    // ونفس مكوّنات الشاشة.
                    if (_cancelAction != RequestCancelAction.none) ...[
                      const SizedBox(height: AppSpace.x4),
                      AppButtonSecondary(
                        label: _cancelAction == RequestCancelAction.discardDraft
                            ? 'إلغاء المسودة'
                            : 'إلغاء الطلب',
                        onPressed: _busy ? null : _cancel,
                      ),
                    ],
                    if (question != null) ...[
                      const SizedBox(height: AppSpace.x4),
                      AppCard(
                        borderColor: AppColors.warmBorder,
                        fillColor: AppColors.warmBg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'سؤال من الفريق',
                              style: AppType.of(context).bodyStrong.copyWith(color: AppColors.warm),
                            ),
                            const SizedBox(height: AppSpace.x1),
                            Text(question, style: AppType.of(context).caption.copyWith(color: AppColors.warm)),
                            const SizedBox(height: AppSpace.x2),
                            AppButtonSecondary(
                              label: 'افتح المحادثة',
                              onPressed: _openingChat ? null : _openChat,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
