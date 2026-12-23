import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/delivery_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../../../widgets/omran_dialogs.dart';
import 'journey_shared.dart';
import '../../../widgets/design_kit.dart';
import 'production_data.dart';
import 'production_view.dart';
import '../../../core/json_num.dart';

/// أقل نسبة تظهر على الشريط في أول يوم، عشان التنفيذ يبان إنه بدأ.
const double _kMinProgress = 0.02;

/// حالة الطلب: الطلب المتسلّم مش محتاج شريط مدة، محتاج يقول اتسلّم إمتى.
final _requestStatusProvider = FutureProvider.autoDispose
    .family<String, String>((ref, id) async {
      final row = await ref.watch(requestRepositoryProvider).fetchRequest(id);
      return (row?['status'] as String?) ?? '';
    });

final _deliveryProvider = FutureProvider.autoDispose.family<Delivery?, String>(
  (ref, id) => ref.watch(deliveryRepositoryProvider).fetchDelivery(id),
);

/// محادثة الطلب نفسه — نفس اللي تفاصيل الطلب بتفتحها
/// (ensure_request_conversation)، مش قايمة المحادثات.
final _requestConversationProvider = FutureProvider.autoDispose
    .family<String, String>(
      (ref, requestId) =>
          ref.watch(chatRepositoryProvider).openRequestChat(requestId),
    );

/// /order/:id/production — the production feed, newest first.
class OrderProductionScreen extends ConsumerWidget {
  const OrderProductionScreen({super.key, required this.requestId});
  final String requestId;

  /// بيفتح محادثة الطلب: نفس منطق تفاصيل الطلب — الدالة بتعمل المحادثة لو
  /// مش موجودة وبترجع id بتاعها، وبعدها شاشة المحادثة.
  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
    try {
      final conversationId = await ref.read(
        _requestConversationProvider(requestId).future,
      );
      if (!context.mounted) return;
      context.push('/chat/$conversationId');
    } catch (e) {
      logError('order_production_screen._openChat', e);
      if (!context.mounted) return;
      showOmranToast(
        context,
        failureFrom(e, operation: 'open_request_chat').message,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(orderStagesProvider(requestId));
    return LiveRefresh(
      specs: [
        ('order_stages', 'request_id', requestId),
        ('order_stage_photos', 'request_id', requestId),
      ],
      onEvent: () => ref.invalidate(orderStagesProvider(requestId)),
      child: Scaffold(
        backgroundColor: AppColors.canvasTop,
        appBar: JourneyAppBar(
          title: 'التنفيذ والتسليم',
          // رقم الطلب في شيب صغير على الشمال، والعنوان على اليمين.
          reference: snap.value?['order_number'] as String?,
          background: AppColors.canvasTop,
        ),
        body: snap.when(
          loading: () => const AppLoadingBar(),
          error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل مراحل الإنتاج',
            onRetry: () => ref.invalidate(orderStagesProvider(requestId)),
          ),
          data: (d) => WarmBackdrop(
            child: _ProductionBody(
            data: d,
            requestId: requestId,
              onChat: () => _openChat(context, ref),
            ),
          ),
        ),
      ),
    );
  }
}

/// حساب المدة والعدّاد — برّه الرسم، عشان الشاشة تفضل عرض بس.
class _ProductionSummary {
  const _ProductionSummary({
    required this.isDone,
    required this.readyForDelivery,
    required this.deliveryDate,
    required this.dayNumber,
    required this.totalDays,
    required this.remainingDays,
    required this.progress,
    required this.progressValue,
    required this.progressNote,
    required this.engineerMeta,
  });

  factory _ProductionSummary.from({
    required Map<String, dynamic> data,
    required bool isDone,
    required bool readyForDelivery,
    required String deliveredOn,
  }) {
    final leadDays = asInt(data['lead_days'], 0);
    final elapsedDays = asInt(data['elapsed_days'], 0);
    final deliveryDate = formatDateAr(data['delivery_date'] as String?);
    final engineer = (data['engineer_name'] as String? ?? '').trim();
    final engineerHours = asIntOrNull(data['engineer_hours']);

    // أول يوم هو «يوم ١» مش «يوم ٠».
    final dayNumber = elapsedDays < 0 ? 1 : elapsedDays + 1;
    // «يوم ١ من ٣٠» معناها إن يوم واحد عدّى، فالفاضل ٢٩.
    final remainingDays = leadDays > 0
        ? (leadDays - dayNumber).clamp(0, leadDays)
        : 0;

    final String progressValue;
    final String? progressNote;
    if (isDone) {
      progressValue = deliveredOn.isEmpty ? 'اتسلّم' : 'اتسلّم في $deliveredOn';
      progressNote = null;
    } else if (leadDays > 0) {
      progressValue =
          'يوم ${formatCountAr(dayNumber)} من ${formatCountAr(leadDays)}';
      final left = remainingDays == 0
          ? 'المدة خلصت، والورشة بكمّلها'
          : 'فاضل ${formatCountAr(remainingDays)} يوم';
      progressNote = deliveryDate.isEmpty
          ? left
          : '$left · التسليم المتوقع $deliveryDate';
    } else {
      progressValue = elapsedDays > 0
          ? '${formatCountAr(elapsedDays)} يوم'
          : 'لسه ما بدأش';
      progressNote = deliveryDate.isEmpty
          ? null
          : 'التسليم المتوقع $deliveryDate';
    }

    // الشريط بيعكس الأيام اللي عدت، وأول يوم بيبان فيه إن التنفيذ بدأ.
    var dayProgress = leadDays > 0
        ? (elapsedDays / leadDays).clamp(0.0, 1.0)
        : 0.0;
    if (leadDays > 0 && dayProgress <= 0) {
      dayProgress = (1 / leadDays).clamp(_kMinProgress, 1.0);
    }

    final metaParts = <String>[
      if (engineer.isNotEmpty) 'مهندس التنفيذ: $engineer',
      if (engineer.isNotEmpty && engineerHours != null && engineerHours > 0)
        '${formatCountAr(engineerHours)} ساعة',
    ];

    return _ProductionSummary(
      isDone: isDone,
      readyForDelivery: readyForDelivery,
      deliveryDate: deliveryDate,
      dayNumber: dayNumber,
      totalDays: leadDays,
      remainingDays: remainingDays,
      progress: dayProgress,
      progressValue: progressValue,
      progressNote: progressNote,
      engineerMeta: metaParts.isEmpty ? null : metaParts.join(' · '),
    );
  }

  final bool isDone;
  final bool readyForDelivery;
  final String deliveryDate;
  final int dayNumber;
  final int totalDays;
  final num remainingDays;
  final double progress;
  final String progressValue;
  final String? progressNote;
  final String? engineerMeta;

  /// «٢٩ يوم» — كارد «فاضل». null للطلب المتسلّم أو من غير مدة.
  String? get daysLeft => isDone || totalDays <= 0
      ? null
      : '${formatCountAr(remainingDays)} يوم';
}

class _ProductionBody extends ConsumerWidget {
  const _ProductionBody({
    required this.data,
    required this.requestId,
    required this.onChat,
  });

  final Map<String, dynamic> data;
  final String requestId;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(_requestStatusProvider(requestId)).valueOrNull ?? '';
    final isDone = status == 'delivered' || status == 'closed';
    final deliveredOn = formatDateAr(
      ref.watch(_deliveryProvider(requestId)).valueOrNull?.deliveredAt,
    );
    final summary = _ProductionSummary.from(
      data: data,
      isDone: isDone,
      readyForDelivery: status == 'ready_for_delivery',
      deliveredOn: deliveredOn,
    );

    final stages = buildStages(data, allDone: isDone);
    final currentStage = currentStageOf(stages);
    final heroUrls =
        currentStage == null
        ? const <String>[]
        : ref
                  .watch(stagePhotoUrlsProvider((requestId, currentStage.key)))
                  .valueOrNull ??
              const <String>[];

    return ProductionView(
      heroImage: heroUrls.isEmpty
          ? null
          : ref.watch(stageImageBuilderProvider)(heroUrls.first),
      // رقم الطلب في الهيدر — مش مكرر فوق الصورة.
      heroBadge: null,
      progressLabel: isDone ? 'التسليم' : 'مدة التنفيذ',
      progressValue: summary.progressValue,
      progress: summary.progress,
      showProgress: !isDone,
      progressNote: summary.progressNote,
      daysLeft: summary.daysLeft,
      deliveryDate: summary.deliveryDate.isEmpty
          ? null
          : summary.deliveryDate,
      currentTitle: isDone ? null : currentStage?.title,
      currentSubtitle: currentStage == null
          ? null
          : (formatDateAr(currentStage.happenedOn).isEmpty
                ? null
                : 'بدأت ${formatDateAr(currentStage.happenedOn)}'),
      currentNote: currentStage?.note,
      currentDelayReason: currentStage?.delayReason,
      currentMeta: isDone ? null : summary.engineerMeta,
      stages: stages,
      onChat: onChat,
      onStageTap: (stage) =>
          context.push('/order/$requestId/stage/${stage.key}'),
      onDelivery: summary.readyForDelivery
          ? () => context.push('/request/$requestId/delivery')
          : null,
      dayNumber: summary.totalDays > 0 ? summary.dayNumber : null,
      totalDays: summary.totalDays > 0 ? summary.totalDays : null,
    );
  }
}
