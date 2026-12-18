import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/ops_config.dart';
import '../../../data/journey_repository.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import 'journey_shared.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

final _receiptProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, id) => ref.watch(journeyRepositoryProvider).receipt(id),
);

final _receiptPhotoUrlsProvider =
    FutureProvider.family<List<String>, (String, List)>((ref, args) async {
      ref.watch(realtimeDbTickProvider); // realtime refresh
  final catalog = ref.watch(catalogRepositoryProvider);
  final out = <String>[];
  for (final p in args.$2) {
    try {
      out.add(await catalog.signedUrl('request-media', p['path'] as String));
    } catch (e) {
      logError('order_receipt_screen._receiptPhotoUrlsProvider', e);
}
  }
  return out;
});

/// /order/:id/receipt — the order as it was received. Read-only.
class OrderReceiptScreen extends ConsumerWidget {
  const OrderReceiptScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(_receiptProvider(requestId));
    return LiveRefresh(
      specs: [
        ('requests', 'id', requestId),
        ('request_status_history', 'request_id', requestId),
      ],
      onEvent: () => ref.invalidate(_receiptProvider(requestId)),
      child: Scaffold(
      appBar: JourneyAppBar(
          title: 'استلام الطلب', reference: snap.value?['order_number'] as String?),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل الطلب',
            onRetry: () => ref.invalidate(_receiptProvider(requestId))),
        data: (d) => _ReceiptBody(data: d, requestId: requestId),
      ),
      ),
    );
  }
}

class _ReceiptBody extends ConsumerWidget {
  const _ReceiptBody({required this.data, required this.requestId});
  final Map<String, dynamic> data;
  final String requestId;

  /// الإنتاج بيبدأ بعد التعاقد: المدة من app_config، ومن غيرها سطر من غير رقم.
  String _productionStartLine(WidgetRef ref) {
    final hours = parseConfigCount(data['turnaround_hours']) ??
        ref.watch(opsConfigProvider).valueOrNull?.quoteTurnaroundHours;
    if (hours == null) {
      return 'لو العرض مناسبلك هتأكده ووقّع العقد، والإنتاج هيبدأ بعد التوقيع.';
    }
    return 'لو العرض مناسبلك هتأكده ووقّع العقد، '
        'والإنتاج هيبدأ خلال ${hoursPhrase(hours)}.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submitted = data['submitted_at'] as String? ?? data['created_at'] as String?;
    final date = formatDateAr(submitted);
    final time = formatTimeAr(submitted);
    final photos = (data['photos'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final photoUrls = photos.isEmpty
        ? const <String>[]
        : ref.watch(_receiptPhotoUrlsProvider((requestId, photos))).valueOrNull ??
            const <String>[];
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final finishes = (data['finishes'] as List? ?? const [])
        .whereType<String>()
        .where((f) => f.isNotEmpty)
        .toList();
    final note = data['notes'] as String? ?? '';
    final title = items.isNotEmpty ? items.first['title'] as String? ?? '' : '';

    return ListView(
      padding: const EdgeInsets.all(AppSpace.screenPadding),
      children: [
        // 1. status row
        Row(
          children: [
            const JourneyChip(label: 'تم الاستلام'),
            const Spacer(),
            Text('$date · $time',
                style: AppText.of(context).tiny.copyWith(color: AppColors.disabledText)),
          ],
        ),
        const SizedBox(height: AppSpace.x3),
        // 2. hero card
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (photoUrls.isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16)),
                  child: SizedBox(
                    height: 130,
                    child: Image.network(photoUrls.first,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                ),
              if (photoUrls.isNotEmpty)
                const Divider(height: 1, color: AppColors.rowLine),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title.isNotEmpty)
                      Text(title,
                          style: AppText.of(context).caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (items.isNotEmpty)
                          '${formatCountAr(items.fold<int>(0, (a, e) => a + ((e['qty'] as num?)?.round() ?? 1)))} قطع',
                        'تصميم مخصص',
                      ].join(' · '),
                      style: AppText.of(context).tiny.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x3),
        // 3. customer's words
        if (note.isNotEmpty) ...[
          const JourneySectionHeader(title: 'اللي طلبه', note: 'كلامك وقت الطلب'),
          const SizedBox(height: AppSpace.x2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              border: Border.all(color: AppColors.rowLine),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('«$note»',
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted, height: 1.7)),
          ),
          const SizedBox(height: AppSpace.x3),
        ],
        // 4. pieces
        if (items.isNotEmpty) ...[
          JourneySectionHeader(
              title: 'القطع والمقاسات',
              note: '${formatCountAr(items.length)} قطع'),
          const SizedBox(height: AppSpace.x2),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
            child: Column(children: [
              for (var i = 0; i < items.length; i++)
                _PieceRow(item: items[i], last: i == items.length - 1),
            ]),
          ),
          const SizedBox(height: AppSpace.x3),
        ],
        // 5. photos
        if (photoUrls.isNotEmpty) ...[
          JourneySectionHeader(
              title: 'صورك اللي بعتها',
              note: '${formatCountAr(photoUrls.length)} صور'),
          const SizedBox(height: AppSpace.x2),
          Row(children: [
            for (var i = 0; i < photoUrls.length && i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 62,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Image.network(photoUrls[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                ),
              ),
            ],
            if (photoUrls.length > 3) ...[
              const SizedBox(width: 7),
              Container(
                width: 62, height: 62,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.cardTop,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Text('+${formatCountAr(photoUrls.length - 3)}',
                    style: AppText.of(context).caption.copyWith(
                        fontWeight: FontWeight.w700, color: AppColors.muted)),
              ),
            ],
          ]),
          const SizedBox(height: AppSpace.x3),
        ],
        // 6. finishes
        if (finishes.isNotEmpty) ...[
          const JourneySectionHeader(
              title: 'الخامات والتشطيب', note: 'اللي اتفقنا عليه'),
          const SizedBox(height: AppSpace.x2),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final f in finishes)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.cardTop,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Text(f,
                    style: AppText.of(context).tiny.copyWith(color: AppColors.body)),
              ),
          ]),
          const SizedBox(height: 5),
          Text('التشطيب هو الطبقة الأخيرة اللي بتدي الخشب شكله ولمعانه',
              style: AppText.of(context).tiny.copyWith(color: AppColors.disabledText)),
          const SizedBox(height: AppSpace.x3),
        ],
        // 7. what's next
        const JourneySectionHeader(title: 'إيه اللي جاي'),
        const SizedBox(height: AppSpace.x2),
        _NextStep(n: '١',
            text: 'الورشة هتراجع طلبك وتبعتلك عرض سعر تفصيلي.'),
        _NextStep(n: '٢', text: _productionStartLine(ref)),
        _NextStep(
            n: '٣',
            text: 'هتتابع كل مرحلة إنتاج بالصور والتواريخ من صفحة طلبك.'),
        JourneyFooter(
            text: 'طلبك اتسجّل يوم $date الساعة $time'),
      ],
    );
  }
}

class _PieceRow extends StatelessWidget {
  const _PieceRow({required this.item, required this.last});
  final Map item;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final spec = item['spec'] as Map? ?? const {};
    final dims = [
      spec['width'], spec['depth'], spec['height']
    ].where((e) => e != null).join('×');
    final dimText = dims.isEmpty ? '' : '$dims سم';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['title'] as String? ?? '',
                    style: AppText.of(context).caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
                if (dimText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(ltrIsolate(dimText),
                        style: AppText.of(context).tiny
                            .copyWith(color: AppColors.muted)),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.hairline),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text('×${formatCountAr((item['qty'] as num?) ?? 1)}',
                style: AppText.of(context).tiny.copyWith(color: AppColors.muted)),
          ),
        ],
      ),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({required this.n, required this.text});
  final String n;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 16, height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.receiptStepBorder),
            ),
            child: Text(n,
                style: AppText.of(context).tiny.copyWith(
                    fontWeight: FontWeight.w700, color: AppColors.accent)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted, height: 1.6)),
          ),
        ],
      ),
    );
  }
}
