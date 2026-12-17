import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/common.dart';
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
    .family<List<String>, (String, List)>((ref, args) async {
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

const _stageTitles = {
  'in_workshop': 'دخل الورشة',
  'manufacturing': 'التصنيع',
  'finishing': 'التشطيب والدهان',
  'assembly': 'التجميع والتسليم',
  'handover': 'التسليم',
};

String _stageTitle(String key) => _stageTitles[key] ?? key;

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
          child: AppButton(
            label: 'افتح محادثة الفني',
            style: AppButtonStyle.outline,
            onPressed: () => _openChat(context, ref),
          ),
        ),
      ]),
      ),
    );
  }
}

class _ProductionBody extends ConsumerWidget {
  const _ProductionBody({required this.data, required this.requestId});
  final Map<String, dynamic> data;
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final defs = (data['defs'] as List? ?? const [])
        .whereType<Map>()
        .toList()
      ..sort((a, b) =>
          ((a['position'] as num?) ?? 0)
              .compareTo((b['position'] as num?) ?? 0));
    final records = (data['records'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final byKey = {for (final r in records) r['stage_key']: r};
    final currentKey = data['current_key'] as String?;
    final count = (data['stage_count'] as num?)?.toInt() ?? defs.length;
    final curIdx = (data['current_index'] as num?)?.toInt() ?? 0;
    final pct = (data['progress_percent'] as num?)?.toInt() ?? 0;
    final lead = (data['lead_days'] as num?)?.toInt() ?? 0;
    final elapsed = (data['elapsed_days'] as num?)?.toInt() ?? 0;
    final delivery = formatDateAr(data['delivery_date'] as String?);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.screenPadding),
      children: [
        // current stage card
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('المرحلة الحالية',
                            style: AppText.of(context).tiny.copyWith(
                                letterSpacing: 0.9,
                                color: AppColors.labelSection)),
                        const SizedBox(height: 2),
                        Text(
                          currentKey == null
                              ? 'لسه مابتديتش'
                              : _stageTitle(currentKey),
                          style: AppText.of(context).caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading),
                        ),
                      ],
                    ),
                  ),
                  Text('المرحلة',
                      style: AppText.of(context).tiny
                          .copyWith(color: AppColors.disabledText)),
                  const SizedBox(width: 6),
                  Text('${formatCountAr(curIdx)} من ${formatCountAr(count)}',
                      style: AppText.of(context).caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: pct / 100,
                  minHeight: 5,
                  backgroundColor: AppColors.rowLine,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.accent),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('${formatCountAr(elapsed)} يوم من ${formatCountAr(lead)}',
                      style: AppText.of(context).tiny
                          .copyWith(color: AppColors.disabledText)),
                  const Spacer(),
                  if (delivery.isNotEmpty)
                    Text('التسليم المتوقع $delivery',
                        style: AppText.of(context).tiny
                            .copyWith(color: AppColors.disabledText)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x3),
        // feed: newest first = defs reversed
        if (records.isEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الإنتاج لسه ماشتغلش', style: AppText.of(context).section),
                const SizedBox(height: AppSpace.x2),
                Text(
                  'أول ما الورشة تبدأ شغل هتنزّل صور وتواريخ كل مرحلة هنا.',
                  style: AppText.of(context).bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
          )
        else ...[
          for (final d in defs.reversed) ...[
            _StageRow(
              def: d,
              record: byKey[d['key']],
              isCurrent: d['key'] == currentKey,
              isLatest: d['key'] == currentKey,
            ),
            const SizedBox(height: AppSpace.x2),
          ],
          Center(
            child: Text('كل مرحلة بتتصوّر من الورشة قبل ما اللي بعدها تبدأ',
                style: AppText.of(context).tiny
                    .copyWith(color: AppColors.disabledText)),
          ),
        ],
        const SizedBox(height: AppSpace.x3),
        // next stage card
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          child: Builder(builder: (_) {
            final nextDef = defs
                .where((d) => byKey[d['key']] == null)
                .firstOrNull;
            if (records.isEmpty) {
              return Row(children: [
                Expanded(
                  child: Text('المرحلة الجاية: ${_stageTitle(defs.isNotEmpty ? defs.first['key'] as String : '')}',
                      style: AppText.of(context).caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading)),
                ),
              ]);
            }
            if (nextDef == null) {
              return Row(children: [
                Expanded(
                  child: Text('قطعتك في الطريق ليك',
                      style: AppText.of(context).caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.heading)),
                ),
              ]);
            }
            return Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('المرحلة الجاية',
                        style: AppText.of(context).tiny
                            .copyWith(color: AppColors.disabledText)),
                    Text(_stageTitle(nextDef['key'] as String),
                        style: AppText.of(context).caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading)),
                  ],
                ),
              ),
            ]);
          }),
        ),
      ],
    );
  }
}

class _StageRow extends ConsumerWidget {
  const _StageRow(
      {required this.def,
      required this.record,
      required this.isCurrent,
      required this.isLatest});
  final Map def;
  final Map? record;
  final bool isCurrent;
  final bool isLatest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = record != null && !isCurrent;
    final photos = (record?['photos'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final urls = photos.isEmpty
        ? const <String>[]
        : ref
                .watch(_stagePhotoUrlsProvider((
                  record!['stage_key'] as String,
                  photos,
                )))
                .valueOrNull ??
            const <String>[];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 25,
            child: Column(
              children: [
                Container(
                  width: isCurrent ? 21 : 15,
                  height: isCurrent ? 21 : 15,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: record == null
                        ? AppColors.surface
                        : AppColors.primary,
                    border: record == null
                        ? Border.all(color: AppColors.quietLine)
                        : isCurrent
                            ? Border.all(
                                color: AppColors.productionCurrentBorder, width: 3)
                            : null,
                  ),
                  child: done || isCurrent
                      ? const Icon(Icons.check,
                          size: 9, color: Colors.white)
                      : null,
                ),
                Expanded(
                  child: Container(
                    width: 1,
                    color: AppColors.hairline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(_stageTitle(def['key'] as String),
                            style: AppText.of(context).caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: record == null
                                    ? AppColors.disabledText
                                    : AppColors.heading)),
                      ),
                      if (record != null)
                        Text(formatDateAr(record!['happened_on'] as String?),
                            style: AppText.of(context).tiny.copyWith(
                                color: AppColors.disabledText)),
                    ],
                  ),
                  if (record?['note'] != null) ...[
                    const SizedBox(height: 2),
                    Text(record!['note'] as String,
                        style: AppText.of(context).caption.copyWith(
                            color: AppColors.muted, height: 1.65)),
                  ],
                  if (record?['expected_on'] != null &&
                      record!['happened_on'] == null) ...[
                    const SizedBox(height: 2),
                    Text('متوقع: ${formatDateAr(record!['expected_on'] as String?)}',
                        style: AppText.of(context).tiny.copyWith(
                            color: AppColors.labelSection)),
                  ],
                  if (record?['delay_reason'] != null) ...[
                    const SizedBox(height: 2),
                    Text('سبب التأخير: ${record!['delay_reason']}',
                        style: AppText.of(context).tiny
                            .copyWith(color: AppColors.warning)),
                  ],
                  if (urls.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    StagePhotoRail(urls: urls),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
