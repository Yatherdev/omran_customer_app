import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'journey_shared.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

final _stagesProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, id) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(journeyRepositoryProvider).stages(id);
  },
);

final _stagePhotoUrlsProvider = FutureProvider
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

/// محادثة الطلب نفسه — نفس اللي تفاصيل الطلب بتفتحها
/// (ensure_request_conversation)، مش قايمة المحادثات.
final _requestConversationProvider = FutureProvider.family<String, String>(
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مش قادرين نفتح المحادثة، جرّب تاني')),
      );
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
          title: 'الإنتاج والتسليم',
          reference: snap.value?['order_number'] as String?),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل مراحل الإنتاج',
            onRetry: () => ref.invalidate(_stagesProvider(requestId))),
        data: (d) => _ProductionBody(data: d, requestId: requestId),
      ),
      bottomNavigationBar: JourneyActionBar(children: [
        Expanded(
          child: AppButtonSecondary(
            label: 'افتح محادثة الفني',
            onPressed: () => _openChat(context, ref),
          ),
        ),
      ]),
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
  const _ProductionBody({required this.data, required this.requestId});
  final Map<String, dynamic> data;
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = (data['records'] as List? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .toList();
    final byKey = {for (final r in records) r['stage_key']: r};
    final lead = (data['lead_days'] as num?)?.toInt() ?? 0;
    final elapsed = (data['elapsed_days'] as num?)?.toInt() ?? 0;
    final delivery = formatDateAr(data['delivery_date'] as String?);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.screenPadding),
      children: [
        for (final key in _visibleStages) ...[
          _StageBlock(
            stageKey: key,
            record: byKey[key],
          ),
          const SizedBox(height: AppSpace.x3),
        ],
        Center(
          child: Text(
            'كل مرحلة بتتصوّر من الورشة قبل ما اللي بعدها تبدأ',
            style: AppText.of(context).tiny
                .copyWith(color: AppColors.disabledText),
          ),
        ),
        if (delivery.isNotEmpty || lead > 0) ...[
          const SizedBox(height: AppSpace.x3),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatCountAr(elapsed)} يوم من ${formatCountAr(lead)}',
                    style: AppText.of(context).tiny
                        .copyWith(color: AppColors.disabledText),
                  ),
                ),
                if (delivery.isNotEmpty)
                  Text('التسليم المتوقع $delivery',
                      style: AppText.of(context).tiny
                          .copyWith(color: AppColors.disabledText)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// بلوك مرحلة واحد: الاسم وتاريخه وشبكة صوره. اللي ما بدأش بيبان باهت.
class _StageBlock extends ConsumerWidget {
  const _StageBlock({required this.stageKey, required this.record});

  final String stageKey;
  final Map<dynamic, dynamic>? record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final started = record != null;
    final happenedOn = formatDateAr(record?['happened_on'] as String?);
    final photos = (record?['photos'] as List? ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .toList();
    final urls = photos.isEmpty
        ? const <String>[]
        : ref
                .watch(_stagePhotoUrlsProvider((stageKey, photos)))
                .valueOrNull ??
            const <String>[];

    final block = AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _stageTitles[stageKey] ?? stageKey,
                  style: AppText.of(context).section.copyWith(
                      fontWeight: FontWeight.w700,
                      color: started
                          ? AppColors.heading
                          : AppColors.disabledText),
                ),
              ),
              if (started)
                Text(
                  happenedOn,
                  style: AppText.of(context).tiny
                      .copyWith(color: AppColors.disabledText),
                )
              else
                Text(
                  'لسه ما بدأت',
                  style: AppText.of(context).tiny
                      .copyWith(color: AppColors.disabledText),
                ),
            ],
          ),
          if (started && record?['note'] != null) ...[
            const SizedBox(height: AppSpace.x2),
            Text(
              record!['note'] as String,
              style: AppText.of(context).caption
                  .copyWith(color: AppColors.muted, height: 1.65),
            ),
          ],
          if (urls.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x3),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final url in urls)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.rowLine,
                        child: const Icon(Icons.image_outlined,
                            size: 18, color: AppColors.muted),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    if (started) return block;
    return Opacity(opacity: 0.45, child: block);
  }
}
