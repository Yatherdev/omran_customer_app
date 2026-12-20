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
import '../../../../widgets/feedback.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_skeleton.dart';
import '../../request/journey_controller.dart';
import '../../request/journey_steps.dart';
import 'request_overview.dart';
import '../../../../core/error_log.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/omran_dialogs.dart';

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
          if (_request == null) _error = 'مش قادرين نحمّل طلبك، جرّب تاني.';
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

  String get _statusLabel => switch (_request?['status']) {
        'draft' => 'مسودة',
        'submitted' => 'تم الإرسال',
        'in_review' => 'جاري المراجعة الفنية',
        'awaiting_customer' => 'نحتاج توضيح بسيط',
        'quoted' => 'عرض السعر جاهز',
        'negotiating' => 'تحت التفاوض',
        'verification_requested' => 'قيد التحقق',
        'awaiting_contract' => 'مستني التعاقد',
        'rejected' => 'محتاج تعديل',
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
    final canDeliver = status == 'ready_for_delivery' ||
        status == 'delivered' ||
        status == 'closed';
    final rows = <Widget>[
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
      showOmranToast(context, isDraft ? 'المسودة اتلغت' : 'الطلب اتلغى');
    } catch (e) {
      logError('request_detail_screen._cancel', e);
      if (!mounted) return;
      setState(() => _error = cancelErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// «كمّل طلبك»: بنقرا الطلب في الكنترولر الأول، فالخطة (عدد الخطوات)
  /// بتبقى معروفة قبل ما الشاشة تفتح — مفيش رقم مخمّن يتغيّر بعدها.
  Future<void> _resume() async {
    final request = _request;
    if (request == null) return;
    final id = request['id'];
    if (id is String && id.isNotEmpty) {
      await ref.read(journeyControllerProvider(id).notifier).ensureRead();
    }
    if (!mounted) return;
    context.push(resumeRouteFor(request));
  }

  @override
  Widget build(BuildContext context) {
    // لايف: أي تغيير في طلبات/عروض/دفعات/مراحل بيعيد تحميل الشاشة في
    // مكانها — من غير ما العميل يقفل ويفتح تاني.
    ref.listen(realtimeDbTickProvider, (_, __) => _load());
    final entries = _entries(context);
    return AppFlowScaffold(
      title: 'متابعة الطلب',
      steps: emptyJourneyPlan.bar,
      step: 1,
      showProgress: false,
      onBack: () => context.go('/requests'),
      banner: _offline
          ? const OmranBanner(
              message: 'مش متصل — ببنعرض آخر حاجة محفوظة',
              tone: OmranBannerTone.warning,
              icon: Icons.wifi_off_outlined,
            )
          : _error == null
              ? null
              : OmranBanner(
                  // الكود للسجل بس؛ العميل مش هيعرف يعمل بيه حاجة.
                  message: _error!,
                  tone: OmranBannerTone.danger,
                  icon: Icons.error_outline,
                  actionLabel: 'جرّب تاني',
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
                        onPressed: _resume,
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
                  ],
                ),
    );
  }
}
