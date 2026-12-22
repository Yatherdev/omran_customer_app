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
    final lead = asInt(data['lead_days'], 0);
    final elapsed = asInt(data['elapsed_days'], 0);
    final delivery = formatDateAr(data['delivery_date'] as String?);
    final orderNumber = (data['order_number'] as String? ?? '').trim();
    final engineer = (data['engineer_name'] as String? ?? '').trim();
    final hours = asIntOrNull(data['engineer_hours']);
    // الطلب اللي اتسلّم خلاص: مفيش معنى لشريط «١ من ١٥ يوم».
    final status =
        ref.watch(_requestStatusProvider(requestId)).valueOrNull ?? '';
    final isDone = status == 'delivered' || status == 'closed';
    final readyForDelivery = status == 'ready_for_delivery';
    final deliveredOn = formatDateAr(
      ref.watch(_deliveryProvider(requestId)).valueOrNull?.deliveredAt,
    );

    final stages = buildStages(data, allDone: isDone);
    final current = currentStageOf(stages);
    final next = nextStageOf(stages);
    final startOn = formatDateAr(
      [
        for (final s in stages)
          if (formatDateAr(s.happenedOn).isNotEmpty) s.happenedOn,
      ].fold<String?>(
        null,
        (min, d) => min == null || (d!.compareTo(min) < 0) ? d : min,
      ),
    );

    // اليوم الحالي من المدة: أول يوم هو «يوم ١» مش «يوم ٠».
    final dayNo = elapsed < 0 ? 1 : elapsed + 1;
    // «يوم ١ من ٣٠» معناها إن يوم واحد عدّى، فالفاضل ٢٩ — نفس الحساب،
    // مفيش رقمين بيتناقضوا على الشاشة.
    final remaining = lead > 0 ? (lead - dayNo).clamp(0, lead) : 0;
    final String value;
    final String? note;
    if (isDone) {
      value = deliveredOn.isEmpty ? 'اتسلّم' : 'اتسلّم في $deliveredOn';
      note = null;
    } else if (lead > 0) {
      value = 'يوم ${formatCountAr(dayNo)} من ${formatCountAr(lead)}';
      final left = remaining == 0
          ? 'المدة خلصت، والورشة بكمّلها'
          : 'فاضل ${formatCountAr(remaining)} يوم';
      note = delivery.isEmpty ? left : '$left · التسليم المتوقع $delivery';
    } else {
      value = elapsed > 0 ? '${formatCountAr(elapsed)} يوم' : 'لسه ما بدأش';
      note = delivery.isEmpty ? null : 'التسليم المتوقع $delivery';
    }

    // الشريط بيعكس الأيام اللي عدت، وبيفضل باين إن التنفيذ بدأ من أول يوم.
    var dayProgress = lead > 0 ? (elapsed / lead).clamp(0.0, 1.0) : 0.0;
    // أول يوم: الشريط مش فاضي — بيبان إن التنفيذ بدأ.
    if (lead > 0 && dayProgress <= 0) {
      dayProgress = (1 / lead).clamp(0.02, 1.0);
    }
    final progress = dayProgress;

    final facts = <(String, String)>[
      if (orderNumber.isNotEmpty) ('رقم الطلب', orderNumber),
      if (startOn.isNotEmpty) ('بداية التنفيذ', startOn),
      if (delivery.isNotEmpty) ('التسليم المتوقع', delivery),
      if (engineer.isNotEmpty) ('مهندس التنفيذ', engineer),
      // الساعات معلومة لوحدها: مش ملزوقة في الاسم.
      if (engineer.isNotEmpty && hours != null && hours > 0)
        ('ساعات المهندس', '${formatCountAr(hours)} ساعة'),
    ];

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
      // رقم الطلب بقى في الهيدر تحت العنوان — مش مكرر فوق الصورة.
      heroBadge: null,
      progressLabel: isDone ? 'التسليم' : 'مدة التنفيذ',
      progressValue: value,
      progress: progress,
      showProgress: !isDone,
      progressNote: note,
      daysLeft: isDone || lead <= 0
          ? null
          : '${formatCountAr((lead - dayNo).clamp(0, lead))} يوم',
      deliveryDate: delivery.isEmpty ? null : delivery,
      currentTitle: isDone ? null : current?.title,
      currentSubtitle: current == null
          ? null
          : (formatDateAr(current.happenedOn).isEmpty
                ? null
                : 'بدأت ${formatDateAr(current.happenedOn)}'),
      currentNote: current?.note,
      currentDelayReason: current?.delayReason,
      nextLine: isDone
          ? null
          : next == null
          ? null
          : 'بعدها: ${next.title}'
                '${formatDateAr(next.expectedOn).isEmpty ? (delivery.isEmpty ? '' : ' — المتوقع $delivery') : ' — المتوقع ${formatDateAr(next.expectedOn)}'}',
      facts: facts,
      stages: stages,
      onChat: onChat,
      onStageTap: (stage) =>
          context.push('/order/$requestId/stage/${stage.key}'),
      onDelivery: readyForDelivery
          ? () => context.push('/request/$requestId/delivery')
          : null,
      dayNumber: lead > 0 ? dayNo : null,
      totalDays: lead > 0 ? lead : null,
    );
  }
}
