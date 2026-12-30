import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/delivery_repository.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../../../widgets/omran_dialogs.dart';
import 'journey_shared.dart';
import '../../../widgets/design_kit.dart';
import 'production_data.dart';
import '../../../../l10n/app_localizations.dart';
import 'production_view.dart';

/// /order/:id/production — the production feed, newest first.
class OrderProductionScreen extends ConsumerWidget {
  const OrderProductionScreen({super.key, required this.requestId});
  final String requestId;

  /// بيفتح محادثة الطلب: نفس منطق تفاصيل الطلب — الدالة بتعمل المحادثة لو
  /// مش موجودة وبترجع id بتاعها، وبعدها شاشة المحادثة.
  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
    try {
      final conversationId = await ref.read(
        requestConversationProvider(requestId).future,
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
    final l10n = AppLocalizations.of(context);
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
          title: l10n.delivery,
          // رقم الطلب في شيب صغير على الشمال، والعنوان على اليمين.
          // valueOrNull مش value: في حالة الخطأ value بترمي الاستثناء من
          // جوه build، فالشاشة كانت بتقع بدل ما تعرض رسالة الخطأ.
          reference: snap.valueOrNull?['order_number'] as String?,
          background: AppColors.canvasTop,
        ),
        body: snap.when(
          loading: () => AppLoadingBar(
            label: AppLocalizations.of(context).prodStagesLoading,
            onRetry: () => ref.invalidate(orderStagesProvider(requestId)),
          ),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_production'),
            title: AppLocalizations.of(context).prodStagesError,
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
    final l10n = AppLocalizations.of(context);
    final status =
        ref.watch(requestStatusProvider(requestId)).valueOrNull ?? '';
    final isDone = status == 'delivered' || status == 'closed';
    final deliveredOn = AppFormats.of(l10n.localeName).date(
      ref.watch(requestDeliveryProvider(requestId)).valueOrNull?.deliveredAt,
    );
    final summary = ProductionSummary.from(
      data: data,
      isDone: isDone,
      readyForDelivery: status == 'ready_for_delivery',
      deliveredOn: deliveredOn,
      l10n: l10n,
    );

    final stages = buildStages(data, allDone: isDone);
    final currentStage = currentStageOf(stages);

    return ProductionView(
      progressLabel: isDone ? l10n.stageTitleHandover : l10n.docExecutionPeriod,
      progressValue: summary.progressValue,
      progress: summary.progress,
      showProgress: !isDone,
      progressNote: summary.progressNote,
      daysLeft: summary.daysLeftLabel(l10n),
      deliveryDate: summary.deliveryDate.isEmpty ? null : summary.deliveryDate,
      currentTitle: isDone || currentStage == null
          ? null
          : stageTitleFor(l10n, currentStage.key),
      currentNote: currentStage?.note,
      currentDelayReason: currentStage?.delayReason,
      currentMeta: isDone ? null : summary.engineerMeta,
      stages: stages,
      onChat: onChat,
      onStageTap: (stage) =>
          context.push('/order/$requestId/stage/${stage.key}'),
      dayNumber: summary.totalDays > 0 ? summary.dayNumber : null,
      totalDays: summary.totalDays > 0 ? summary.totalDays : null,
    );
  }
}
