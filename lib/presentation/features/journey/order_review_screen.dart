import 'package:flutter/material.dart';
import '../../../core/app_failure.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/ops_config.dart';
import '../../../data/inspection_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/pin_math.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../../../widgets/omran_surfaces.dart';
import 'journey_shared.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/app_refresh.dart';
import '../../../core/json_num.dart';

part 'order_review_notes.dart';
part 'order_review_photos.dart';

final _reviewProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(realtimeDbTickProvider);
      return ref.watch(journeyRepositoryProvider).review(id);
    });

/// Signed URLs for every photo path in a room, keyed by the paths joined
/// with newlines (stable provider key).
final _reviewPhotoUrlsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, key) async {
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

/// قيمة العدّاد: «—» بدل صفر، عشان الخانة ما تطلعش نقطة أو فاضية.
String _countOrDash(int n) => n > 0 ? formatCountAr(n) : '—';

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
      if (mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'respond_to_change').message,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// «اطلب عرض سعر» — يقفل مرحلة المراجعة عشان الفني يكتب العرض.
  Future<void> _requestQuote() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(journeyRepositoryProvider).approveReview(widget.requestId);
      if (!mounted) return;
      showOmranToast(context, 'وصل طلبك للفني، هيبعتلك عرض السعر');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final text = e.toString();
      showOmranToast(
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
    final note = await showOmranPrompt(
      context,
      title: 'ليه مش موافق؟',
      hint: 'اكتب للموظف إيه اللي مش مناسب',
      confirmLabel: 'ابعت الرد',
    );
    return note;
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(_reviewProvider(widget.requestId));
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
          // الهيدر على السلم: العنوان ٢٠/٧٠٠ والرقم تحته في نفس البلوك،
          // ومحاذاة للبداية. السطر الفرعي اتشال لأنه كان بيكرر عدد القطع
          // والصور اللي في الكارت تحت، والجملة نفسها موجودة في صف «المراجعة».
          stacked: true,
          title: 'المراجعة الفنية',
          reference: 'طلب رقم ${ltrIsolate(orderRef(widget.requestId))}',
        ),
        body: AppRefresh(
          onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
            _reviewProvider(widget.requestId),
          ]),
          child: snap.when(
            loading: () => const AppLoadingBar(),
            error: (_, __) => AppErrorState(
              title: 'مش قادرين نحمّل المراجعة',
              onRetry: () => ref.invalidate(_reviewProvider(widget.requestId)),
            ),
            data: (d) => _ReviewBody(
              data: d,
              requestId: widget.requestId,
              busy: _busy,
              onRespond: _respond,
              onRequestQuote: _requestQuote,
              // مدة المراجعة من app_config، ومفيش رقم افتراضي في الواجهة.
              turnaroundHours: ref
                  .watch(opsConfigProvider)
                  .valueOrNull
                  ?.quoteTurnaroundHours,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody({
    required this.data,
    required this.requestId,
    required this.busy,
    required this.onRespond,
    required this.onRequestQuote,
    required this.turnaroundHours,
  });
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
        l != null && l.whereType<Map<String, dynamic>>().any(_hasReply);
    for (final n in (data['general_notes'] as List? ?? const [])) {
      if (n is Map<String, dynamic> && _hasReply(n)) return true;
    }
    for (final r
        in (data['rooms'] as List? ?? const [])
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
      for (final p
          in ((r['photos'] as List?) ?? const [])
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
      final section = AppText.of(
        context,
      ).sectionTitle.copyWith(color: AppColors.heading);
      final caption = AppText.of(
        context,
      ).caption.copyWith(color: AppColors.muted);
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          // نتيجة المعاينة مكانها هنا: صفحة المراجعة الفنية، مش صفحة الطلب.
          _InspectionResultTile(requestId: requestId),
          OmranSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الشريحة لوحدها في سطرها — مفيش أيقونة معلّقة في الطرف التاني.
                const OmranStatusPill(
                  label: 'قيد المراجعة',
                  tone: OmranPillTone.warm,
                ),
                const SizedBox(height: AppSpace.x2),
                Text('الورشة لسه بتراجع طلبك', style: section),
                const SizedBox(height: AppSpace.x2),
                Text(
                  _waitingLine(),
                  style: AppText.of(context).body
                      .copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          // على ٣٢٠ التلات أسماء الطويلة مابتدخلش في السطر: بنقصّر النص
          // بدل ما نغيّر المقاس أو نكبّر الصف — والاسم الطويل بيفضل زي ما
          // هو على أي عرض أوسع.
          LayoutBuilder(
            builder: (context, box) {
              final tight = box.maxWidth < 300;
              return OmranSurface(
                child: OmranWaitStepper(
                  doneLabel: tight ? 'الاستلام' : 'استلمنا طلبك',
                  currentLabel: tight ? 'المراجعة' : 'المراجعة الفنية',
                  nextLabel: tight ? 'العرض' : 'عرض السعر',
                  labelWidth: tight ? 82 : 88,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.x3),
          // مفيش أوض = مفيش حاجة نقول إنها وصلت: الكارت بيتشال بدل ما
          // يعرض أصفار (الصفر العربي-هندي شكله نقطة) أو شرطات.
          if (rooms.isNotEmpty) ...[
            OmranSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('إيه اللي وصلنا منك', style: section),
                  const SizedBox(height: AppSpace.x2),
                  Row(
                    children: [
                      OmranStatTile(
                        value: _countOrDash(rooms.length),
                        label: rooms.length <= 1 ? 'قطعة' : 'قطع',
                      ),
                      const SizedBox(width: 7),
                      OmranStatTile(value: _countOrDash(photos), label: 'صور'),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x1),
                  const OmranKeyValueRow(
                    label: 'المراجعة',
                    value: 'بيتم قبل التصنيع',
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpace.x3),
          OmranSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إيه اللي جاي', style: section),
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
                      Text(
                        'المراجعة خلصت من غير ملاحظات',
                        style: AppText.of(
                          context,
                        ).sectionTitle.copyWith(color: AppColors.heading),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      Text(
                        'الخبير راجع الطلب ومفيش حاجة محتاجة تعديل.',
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.muted)
                            .copyWith(color: AppColors.muted),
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
                    compact: compact,
                  ),
                  SizedBox(height: gap),
                ],
              ],
              for (final c in changes) ...[
                _ChangeCard(change: c, busy: busy, onRespond: onRespond),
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

/// نتيجة المعاينة كما وصلت من الشركة — كارت صغير في صفحة المراجعة الفنية.
///
/// بيظهر بس لما المعاينة تكون خلصت؛ غير كده مابيرسمش حاجة.
class _InspectionResultTile extends ConsumerWidget {
  const _InspectionResultTile({required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = ref.watch(requestInspectionProvider(requestId)).valueOrNull;
    if (row == null || row['status'] != 'done') return const SizedBox.shrink();
    final text = AppText.of(context);
    final when = row['completed_at'] as String?;
    final note = (row['outcome_note'] as String?)?.trim();
    final day = when?.split('T').first;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: OmranSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_outlined,
                    size: AppIconSize.base, color: AppColors.sage600),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text('تمت المعاينة بنجاح',
                      style: text.cardTitle.copyWith(color: AppColors.heading)),
                ),
              ],
            ),
            if (day != null) ...[
              const SizedBox(height: AppSpace.s4),
              Text('يوم ${formatDateAr(day)}',
                  style: text.caption.copyWith(color: AppColors.muted)),
            ],
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
              Text(note, style: text.body.copyWith(color: AppColors.body)),
            ],
          ],
        ),
      ),
    );
  }
}
