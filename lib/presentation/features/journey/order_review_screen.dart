import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/ops_config.dart';
import '../../../data/journey_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../../../widgets/app_toast.dart';
import '../../../widgets/omran_surfaces.dart';
import 'journey_shared.dart';
import '../../../core/theme/theme.dart';

part 'order_review_notes.dart';
part 'order_review_photos.dart';

final _reviewProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, id) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(journeyRepositoryProvider).review(id);
  },
);

/// Signed URLs for every photo path in a room, keyed by the paths joined
/// with newlines (stable provider key).
final _reviewPhotoUrlsProvider =
    FutureProvider.family<Map<String, String>, String>((ref, key) async {
  final catalog = ref.watch(catalogRepositoryProvider);
  final out = <String, String>{};
  for (final p in key.split('\n')) {
    if (p.trim().isEmpty) continue;
    try {
      out[p] = await catalog.signedUrl('request-media', p);
    } catch (e) {
      logError('order_review_screen._reviewPhotoUrlsProvider', e);
    }
  }
  return out;
});

/// هيدر «المراجعة الفنية»: عددين دايمًا، ومفيش «·» جنب خانة فاضية.
String _headerSubtitle(int rooms, int photos) {
  final roomPart = rooms <= 1 ? 'قطعة واحدة' : '${formatCountAr(rooms)} أوض';
  return '$roomPart · ${formatCountAr(photos)} صور · راجعها الخبير قبل التصنيع';
}

/// /order/:id/review — «المراجعة الفنية»: the technician's review grouped by
/// room, with per-photo pins and the customer's replies.
class OrderReviewScreen extends ConsumerStatefulWidget {
  const OrderReviewScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends ConsumerState<OrderReviewScreen> {
  bool _busy = false;

  Future<void> _respond(String changeId, bool accept) async {
    String? note;
    if (!accept) {
      note = await _askNote();
      if (note == null) return; // العميل قفل الدايلوج
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .respondToChange(changeId, accept, note: note);
      ref.invalidate(_reviewProvider(widget.requestId));
    } catch (e) {
      logError('order_review_screen._respond', e);
      if (mounted) showAppToast(context, 'حصلت مشكلة، جرّب تاني.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// «اطلب عرض سعر» — يقفل مرحلة المراجعة عشان الفني يكتب العرض.
  Future<void> _requestQuote() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .approveReview(widget.requestId);
      if (!mounted) return;
      showAppToast(context, 'وصل طلبك للفني، هيبعتلك عرض السعر');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final text = e.toString();
      showAppToast(
        context,
        text.contains('change_pending')
            ? 'فيه طلب تعديل لسه مستني ردك'
            : 'حصلت مشكلة، جرّب تاني.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askNote() async {
    final c = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ليه مش موافق؟'),
        content: TextField(
          controller: c,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'اكتب للموظف إيه اللي مش مناسب',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: c,
            builder: (_, v, __) => FilledButton(
              onPressed: v.text.trim().length < 3
                  ? null
                  : () => Navigator.pop(ctx, v.text.trim()),
              child: const Text('ابعت الرد'),
            ),
          ),
        ],
      ),
    );
    c.dispose();
    return note;
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(_reviewProvider(widget.requestId));
    final data = snap.valueOrNull;
    String? subtitle;
    if (data != null) {
      final rooms = (data['rooms'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      var photos = 0;
      for (final r in rooms) {
        photos += (r['photos'] as List? ?? const []).length;
      }
      subtitle = _headerSubtitle(rooms.length, photos);
    }
    return LiveRefresh(
      specs: [
        ('order_reviews', 'request_id', widget.requestId),
        ('order_review_notes', null, null),
        ('order_review_note_replies', null, null),
        ('request_photos', null, null),
        ('order_change_requests', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(_reviewProvider(widget.requestId)),
      child: Scaffold(
        appBar: JourneyAppBar(
          title: 'المراجعة الفنية',
          subtitle: subtitle,
          reference: 'طلب رقم ${ltrIsolate(orderRef(widget.requestId))}',
        ),
        body: snap.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => AppErrorState(
              title: 'مش قادرين نحمّل المراجعة',
              onRetry: () =>
                  ref.invalidate(_reviewProvider(widget.requestId))),
          data: (d) => _ReviewBody(
            data: d,
            requestId: widget.requestId,
            busy: _busy,
            onRespond: _respond,
            onRequestQuote: _requestQuote,
            // مدة المراجعة من app_config، ومفيش رقم افتراضي في الواجهة.
            turnaroundHours:
                ref.watch(opsConfigProvider).valueOrNull?.quoteTurnaroundHours,
          ),
        ),
      ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody(
      {required this.data,
      required this.requestId,
      required this.busy,
      required this.onRespond,
      required this.onRequestQuote,
      required this.turnaroundHours});
  final Map<String, dynamic> data;
  final String requestId;
  final bool busy;

  /// مدة المراجعة من app_config (quote_turnaround_hours). null = مش متظبطة.
  final int? turnaroundHours;
  final Future<void> Function(String, bool) onRespond;
  final Future<void> Function() onRequestQuote;

  static bool _hasReply(Map<String, dynamic> n) => n['reply'] is Map;

  static bool _anyReply(Map<String, dynamic> data) {
    bool chkList(List<dynamic>? l) =>
        l != null &&
            l.whereType<Map<String, dynamic>>().any(_hasReply);
    for (final n in (data['general_notes'] as List? ?? const [])) {
      if (n is Map<String, dynamic> && _hasReply(n)) return true;
    }
    for (final r in (data['rooms'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()) {
      if (chkList(r['notes'] as List?)) return true;
    }
    return false;
  }

  /// سطر الانتظار: الرقم من app_config، ومن غيره سطر من غير أي رقم مخترع.
  String _waitingLine() {
    final hours = parseConfigCount(data['turnaround_hours']) ?? turnaroundHours;
    if (hours == null) {
      return 'الورشة بتراجع طلبك دلوقتي. أول ما تخلص هتشوف ملاحظات الفريق هنا.';
    }
    return 'المراجعة بتاخد حوالي ${hoursPhrase(hours)}. '
        'أول ما تخلص هتشوف ملاحظات الفريق هنا.';
  }

  @override
  Widget build(BuildContext context) {
    final review = data['review'] as Map<String, dynamic>?;
    final changes = ((data['changes'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final generalNotes = ((data['general_notes'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final rooms = ((data['rooms'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final compact = rooms.length <= 1;
    final gap = compact ? 8.0 : AppSpace.x3;

    // Review exists but has no notes and no photo annotations anywhere.
    var hasContent = generalNotes.isNotEmpty;
    for (final r in rooms) {
      if (((r['notes'] as List?) ?? const []).isNotEmpty) {
        hasContent = true;
      }
      for (final p in ((r['photos'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()) {
        if (((p['annotations'] as List?) ?? const []).isNotEmpty) {
          hasContent = true;
        }
      }
    }

    // NO REVIEW YET — حالة الانتظار على اتجاه «طبقات»: كارت الحالة، خط
    // الخطوات، ملخص اللي وصلنا، وبعده اللي جاي. مفيش أي رقم مخترع.
    if (review == null) {
      var photos = 0;
      for (final r in rooms) {
        photos += ((r['photos'] as List?) ?? const []).length;
      }
      final section = AppText.of(context).section;
      final caption = AppText.of(context).caption;
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          OmranSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const OmranStatusPill(
                      label: 'قيد المراجعة',
                      tone: OmranPillTone.warm,
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.schedule,
                      size: 16,
                      color: AppColors.brass,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.x2),
                Text('الورشة لسه بتراجع طلبك', style: section),
                const SizedBox(height: AppSpace.x2),
                Text(
                  _waitingLine(),
                  style: AppText.of(context).bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          const OmranSurface(
            child: OmranWaitStepper(
              doneLabel: 'استلمنا طلبك',
              currentLabel: 'المراجعة الفنية',
              nextLabel: 'عرض السعر',
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          OmranSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إيه اللي وصلنا منك',
                    style: section.copyWith(fontSize: 14.5)),
                const SizedBox(height: AppSpace.x2),
                Row(
                  children: [
                    OmranStatTile(
                      value: formatCountAr(rooms.length),
                      label: rooms.length <= 1 ? 'قطعة' : 'قطع',
                    ),
                    const SizedBox(width: 7),
                    OmranStatTile(
                      value: formatCountAr(photos),
                      label: 'صور',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.x1),
                const OmranKeyValueRow(
                  label: 'المراجعة',
                  value: 'راجعها الخبير قبل التصنيع',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          OmranSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إيه اللي جاي', style: section.copyWith(fontSize: 14.5)),
                const SizedBox(height: AppSpace.x2),
                const OmranNextStepRow(
                  index: '١',
                  text: 'الخبير بيراجع صورك ومقاساتك وملاحظاتك.',
                ),
                const OmranNextStepRow(
                  index: '٢',
                  text: 'لو محتاج توضيح، هيبعتلك سؤال هنا في نفس الشاشة.',
                ),
                const OmranNextStepRow(
                  index: '٣',
                  text: 'بعدها بيوصلك عرض السعر ببنود واضحة وإجمالي واحد.',
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          Text(
            'هيوصلك إشعار أول ما المراجعة تخلص.',
            textAlign: TextAlign.center,
            style: caption.copyWith(color: AppColors.faint),
          ),
        ],
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.screenPadding),
            children: [
              _ReviewerCard(review: review),
              SizedBox(height: gap),
              if (!hasContent) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('المراجعة خلصت من غير ملاحظات',
                          style: AppText.of(context).section),
                      const SizedBox(height: AppSpace.x2),
                      Text(
                        'الخبير راجع الطلب ومفيش حاجة محتاجة تعديل.',
                        style: AppText.of(context).caption.copyWith(
                            color: AppColors.muted, height: 1.7),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: gap),
              ],
              if (hasContent) ...[
                if (generalNotes.isNotEmpty) ...[
                  _GeneralNotesCard(notes: generalNotes),
                  SizedBox(height: gap),
                ],
                for (final room in rooms) ...[
                  _RoomBlock(
                      room: room,
                      requestId: requestId,
                      compact: compact),
                  SizedBox(height: gap),
                ],
              ],
              for (final c in changes) ...[
                _ChangeCard(
                    change: c, busy: busy, onRespond: onRespond),
                SizedBox(height: gap),
              ],
            ],
          ),
        ),
        _ReviewFooter(
          requestId: requestId,
          conversationId: data['conversation_id'] as String?,
          hasReplies: _anyReply(data),
          onRequestQuote: onRequestQuote,
        ),
      ],
    );
  }
}