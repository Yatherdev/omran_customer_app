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

  @override
  Widget build(BuildContext context) {
    // لايف: أي تغيير في طلبات/عروض/دفعات/مراحل بيعيد تحميل الشاشة في
    // مكانها — من غير ما العميل يقفل ويفتح تاني.
    ref.listen(realtimeDbTickProvider, (_, __) => _load());
    return AppFlowScaffold(
      title: 'متابعة الطلب',
      onRefresh: _load,
      steps: journeyPlan.bar,
      step: 1,
      showProgress: false,
      onBack: () => context.go('/requests'),
      banner: _offline
          ? const OmranBanner(
              message: 'مش متصل — ببنعرض آخر حاجة محفوظة',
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
              // فشل تحميل ≠ طلب مش موجود. لو فيه خطأ بنقول فشل تحميل
              // وإعادة محاولة، ومابنقولش للعميل إن طلبه مش موجود.
              ? (_error != null
                  ? AppErrorState(
                      title: 'مش قادرين نحمّل طلبك',
                      message: _error,
                      onRetry: () {
                        setState(() {
                          _error = null;
                        });
                        _load();
                      },
                    )
                  : AppEmptyState(
                      title: 'مفيش طلب هنا',
                      message: 'الطلب ده مش موجود أو مش بتاعك.',
                      actionLabel: 'رجوع لطلباتي',
                      onAction: () => context.go('/requests'),
                    ))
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
