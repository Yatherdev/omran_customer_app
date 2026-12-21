import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/delivery_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'journey_shared.dart';
import 'production_view.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../widgets/omran_dialogs.dart';

final _stagesProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, id) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(journeyRepositoryProvider).stages(id);
  },
);

final _stagePhotoUrlsProvider = FutureProvider.autoDispose
    .family<List<String>, (String, List<dynamic>)>((ref, args) async {
    ref.watch(realtimeDbTickProvider);
  final catalog = ref.watch(catalogRepositoryProvider);
  final out = <String>[];
  for (final p in args.$2) {
    try {
      out.add(await catalog.signedUrl('order-stage-photos', p['path'] as String));
    } catch (e) {
      logError('order_production_screen._stagePhotoUrlsProvider', e);
    }
  }
  return out;
});

/// حالة الطلب: الطلب المتسلّم مش محتاج شريط مدة، محتاج يقول اتسلّم إمتى.
final _requestStatusProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, id) async {
    final row = await ref.watch(requestRepositoryProvider).fetchRequest(id);
    return (row?['status'] as String?) ?? '';
  },
);

final _deliveryProvider = FutureProvider.autoDispose.family<Delivery?, String>(
  (ref, id) => ref.watch(deliveryRepositoryProvider).fetchDelivery(id),
);

/// محادثة الطلب نفسه — نفس اللي تفاصيل الطلب بتفتحها
/// (ensure_request_conversation)، مش قايمة المحادثات.
final _requestConversationProvider = FutureProvider.autoDispose.family<String, String>(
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
      final conversationId =
          await ref.read(_requestConversationProvider(requestId).future);
      if (!context.mounted) return;
      context.push('/chat/$conversationId');
    } catch (e) {
      logError('order_production_screen._openChat', e);
      if (!context.mounted) return;
      showOmranToast(context, 'مش قادرين نفتح المحادثة، جرّب تاني.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(_stagesProvider(requestId));
    return LiveRefresh(
      specs: [
        ('order_stages', 'request_id', requestId),
        ('order_stage_photos', 'request_id', requestId),
      ],
      onEvent: () => ref.invalidate(_stagesProvider(requestId)),
      child: Scaffold(
      appBar: JourneyAppBar(
          title: 'التنفيذ والتسليم',
          reference: snap.value?['order_number'] as String?),
      body: snap.when(
        loading: () => const AppLoadingBar(),
        error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل مراحل الإنتاج',
            onRetry: () => ref.invalidate(_stagesProvider(requestId))),
        data: (d) => _ProductionBody(
          data: d,
          requestId: requestId,
          onChat: () => _openChat(context, ref),
        ),
      ),
      ),
    );
  }
}

/// المراحل التلاتة اللي العميل بيشوفها: التصنيع، التشطيب، التسليم.
/// in_workshop وassembly مخفيين من get_order_stages للعميل.
const _visibleStages = ['manufacturing', 'finishing', 'handover'];

const _stageTitles = {
  'manufacturing': 'التصنيع',
  'finishing': 'التشطيب',
  'handover': 'التسليم',
};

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
    final records = (data['records'] as List? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .toList();
    final byKey = {for (final r in records) r['stage_key']: r};
    final lead = (data['lead_days'] as num?)?.toInt() ?? 0;
    final elapsed = (data['elapsed_days'] as num?)?.toInt() ?? 0;
    final delivery = formatDateAr(data['delivery_date'] as String?);
    // الطلب اللي اتسلّم خلاص: مفيش معنى لشريط «١ من ١٥ يوم».
    final status = ref.watch(_requestStatusProvider(requestId)).valueOrNull ?? '';
    final isDone = status == 'delivered' || status == 'closed';
    final deliveredOn = formatDateAr(
        ref.watch(_deliveryProvider(requestId)).valueOrNull?.deliveredAt);
    // الورشة بتسجل أي مرحلة مش بالترتيب، فممكن التسليم يتسجل والتصنيع لأ.
    final lastRecorded =
        _visibleStages.lastIndexWhere((key) => byKey[key] != null);

    return ProductionView(
      progressLabel: isDone ? 'التسليم' : 'مدة التنفيذ',
      progressValue: isDone
          ? (deliveredOn.isEmpty ? 'اتسلّم' : 'اتسلّم في $deliveredOn')
          : lead > 0
              ? '${formatCountAr(elapsed)} من ${formatCountAr(lead)} يوم'
              : '${formatCountAr(elapsed)} يوم',
      progress: lead > 0 ? elapsed / lead : 0,
      showProgress: !isDone,
      progressNote:
          isDone || delivery.isEmpty ? null : 'التسليم المتوقع $delivery',
      stages: [
        for (var i = 0; i < _visibleStages.length; i++)
          _stageOf(context, ref, _visibleStages[i], byKey[_visibleStages[i]],
              // أي مرحلة قبل آخر مرحلة متسجلة وملهاش سجل = الورشة عدّتها.
              skipped: i < lastRecorded),
      ],
      onChat: onChat,
    );
  }

  /// مرحلة واحدة: اللي ليه سجل بدأ، واللي من غير سجل لسه ما بدأ.
  /// التاريخ بيتكتب زي ما الورشة سجلته، ومن غير كلام عن «خلص» لأن
  /// الداتا بتقول إن المرحلة بدأت بس.
  OmranStage _stageOf(BuildContext context, WidgetRef ref, String key,
      Map<dynamic, dynamic>? record,
      {bool skipped = false}) {
    final happenedOn = formatDateAr(record?['happened_on'] as String?);
    final photos = (record?['photos'] as List? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .toList();
    final urls = photos.isEmpty
        ? const <String>[]
        : ref.watch(_stagePhotoUrlsProvider((key, photos))).valueOrNull ??
            const <String>[];
    final note = (record?['note'] as String?)?.trim();
    return OmranStage(
      title: _stageTitles[key] ?? key,
      state: record == null ? (skipped ? 'skipped' : 'next') : 'current',
      note: (note == null || note.isEmpty) ? null : note,
      dateLabel: happenedOn.isEmpty ? null : happenedOn,
      photos: [for (final url in urls) NetworkImage(url)],
    );
  }
}
