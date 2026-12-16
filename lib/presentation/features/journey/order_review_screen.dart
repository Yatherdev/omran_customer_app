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
import '../../widgets/app_image.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/inputs.dart';
import '../../widgets/live_refresh.dart';
import '../../widgets/overlays.dart';
import 'journey_shared.dart';
import '../../../core/theme/theme.dart';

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
      if (mounted) showAppToast(context, 'حصلت مشكلة، جرّب تاني');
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
            : 'مانفعش، جرّب تاني.',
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
          reference: 'طلب رقم ${orderRef(widget.requestId)}',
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

    // NO REVIEW YET
    if (review == null) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الورشة لسه بتراجع طلبك', style: AppText.of(context).section),
                const SizedBox(height: AppSpace.x2),
                Text(
                  _waitingLine(),
                  style: AppText.of(context).bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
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

// ---------------------------------------------------------------------------
// Reviewer card
// ---------------------------------------------------------------------------

class _ReviewerCard extends StatelessWidget {
  const _ReviewerCard({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final rawName = (review['reviewer_name'] as String? ?? '').trim();
    final name = rawName.isEmpty ? 'فريق عمران' : rawName;
    final date = formatDateAr(review['reviewed_at'] as String?);
    final time = formatTimeAr(review['reviewed_at'] as String?);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary,
            child: Text(
              name.characters.first,
              style: AppText.of(context).caption.copyWith(
                  color: const Color(0xFFF6EEE0),
                  fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: AppText.of(context).caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading)),
                Text('خبير في فريق عمران · راجع طلبك',
                    style: AppText.of(context).tiny
                        .copyWith(color: AppColors.disabledText)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(date,
                  style: AppText.of(context).tiny
                      .copyWith(color: AppColors.disabledText)),
              Text(time,
                  style: AppText.of(context).tiny
                      .copyWith(color: AppColors.disabledText)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// General notes card (whole request, no room)
// ---------------------------------------------------------------------------

class _GeneralNotesCard extends StatelessWidget {
  const _GeneralNotesCard({required this.notes});
  final List<Map<String, dynamic>> notes;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('ملاحظات عامة على الطلب',
                      style: AppText.of(context).section)),
              const JourneyChip(label: 'على الطلب كله'),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, color: AppColors.rowLine),
            _NoteLine(text: notes[i]['body'] as String? ?? ''),
          ],
        ],
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Text(text,
          style: AppText.of(context).caption
              .copyWith(color: AppColors.muted, height: 1.7)),
    );
  }
}

// ---------------------------------------------------------------------------
// Room block
// ---------------------------------------------------------------------------

IconData _roomIcon(String name) {
  if (name.contains('مطبخ')) return Icons.kitchen_outlined;
  if (name.contains('نوم') || name.contains('غرفة')) {
    return Icons.bed_outlined;
  }
  if (name.contains('تليفزيون') || name.contains('تلفزيون')) {
    return Icons.tv_outlined;
  }
  if (name.contains('سفرة') || name.contains('دريسنج')) {
    return Icons.table_restaurant_outlined;
  }
  return Icons.chair_outlined;
}

String _notesCountLabel(int n) => switch (n) {
      1 => 'ملاحظة واحدة',
      2 => 'ملاحظتين',
      _ => '${formatCountAr(n)} ملاحظات',
    };

class _RoomBlock extends StatelessWidget {
  const _RoomBlock(
      {required this.room,
      required this.requestId,
      required this.compact});
  final Map<String, dynamic> room;
  final String requestId;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rawName = (room['name'] as String? ?? '').trim();
    final name = rawName.isEmpty ? 'أوضة' : rawName;
    final lineName = rawName.isEmpty ? 'الأوضة دي' : rawName;
    final notes = ((room['notes'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final photos = ((room['photos'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final innerGap = compact ? 8.0 : 10.0;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // room header: icon + name right, notes-count chip left
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_roomIcon(name),
                    size: 17, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(name, style: AppText.of(context).section)),
              if (notes.isNotEmpty)
                JourneyChip(label: _notesCountLabel(notes.length)),
            ],
          ),
          SizedBox(height: innerGap),
          if (notes.isEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.oakHighlight,
                  ),
                  child: const Icon(Icons.check,
                      size: 13, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الخبير راجع $lineName ومفيش عليها ملاحظات. مفيش تعديل مطلوب، والطلب زي ما هو.',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted, height: 1.7),
                  ),
                ),
              ],
            )
          else
            for (var i = 0; i < notes.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, color: AppColors.rowLine),
              _RoomNote(note: notes[i], requestId: requestId),
            ],
          if (photos.isNotEmpty) ...[
            SizedBox(height: innerGap),
            _RoomPhotos(photos: photos),
          ] else ...[
            SizedBox(height: innerGap),
            Text('مفيش صور مرفوعة للأوضة دي.',
                style: AppText.of(context).tiny
                    .copyWith(color: AppColors.disabledText)),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// One room note + its reply editor
// ---------------------------------------------------------------------------

class _RoomNote extends ConsumerStatefulWidget {
  const _RoomNote({required this.note, required this.requestId});
  final Map<String, dynamic> note;
  final String requestId;

  @override
  ConsumerState<_RoomNote> createState() => _RoomNoteState();
}

class _RoomNoteState extends ConsumerState<_RoomNote> {
  bool _editing = false;
  bool _saving = false;
  late final TextEditingController _controller;

  String get _noteId => widget.note['id'] as String? ?? '';
  Map<String, dynamic>? get _reply => widget.note['reply'] as Map<String, dynamic>?;
  bool get _hasReply => _reply != null;

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: _reply?['body'] as String? ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(journeyRepositoryProvider)
          .saveNoteReply(_noteId, body);
      ref.invalidate(_reviewProvider(widget.requestId));
      if (mounted) setState(() => _editing = false);
    } catch (e) {
      logError('order_review_screen._RoomNote._save', e);
      if (mounted) showAppToast(context, 'حصلت مشكلة، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.note['body'] as String? ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: body,
                  style: AppText.of(context).caption.copyWith(
                      color: AppColors.muted, height: 1.7)),
              if (!_editing)
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _editing = true;
                      _controller.text =
                          _reply?['body'] as String? ?? '';
                    }),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: 6),
                      child: Text(
                        _hasReply ? 'تعديل' : 'رد',
                        style: AppText.of(context).tiny.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          if (_editing) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _controller,
                    hint: 'اكتب ردك على الملاحظة دي',
                    maxLines: 3,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: 'احفظ الملاحظة',
                  expand: false,
                  isLoading: _saving,
                  onPressed: _controller.text.trim().isEmpty
                      ? null
                      : _save,
                ),
              ],
            ),
          ] else if (_hasReply) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ردك المحفوظ',
                      style: AppText.of(context).tiny.copyWith(
                          color: AppColors.labelSection)),
                  const SizedBox(height: 2),
                  Text(_reply!['body'] as String? ?? '',
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.body)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Photo rail for one room: 3:2 pager, pins, arrows, dots, comments
// ---------------------------------------------------------------------------

class _RoomPhotos extends ConsumerStatefulWidget {
  const _RoomPhotos({required this.photos});
  final List<Map<String, dynamic>> photos;

  @override
  ConsumerState<_RoomPhotos> createState() => _RoomPhotosState();
}

class _RoomPhotosState extends ConsumerState<_RoomPhotos> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0 || i >= widget.photos.length) return;
    _controller.animateToPage(i,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) return const SizedBox.shrink();
    final paths = [
      for (final p in photos) p['storage_path'] as String? ?? ''
    ];
    final urls = ref
            .watch(_reviewPhotoUrlsProvider(paths.join('\n')))
            .valueOrNull ??
        const <String, String>{};
    final single = photos.length == 1;
    final totalAnnotations = photos.fold<int>(
        0,
        (a, p) =>
            a + ((p['annotations'] as List?) ?? const []).length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 3 / 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (ctx, i) {
                    final photo = photos[i];
                    final path = photo['storage_path'] as String? ?? '';
                    final annotations =
                        ((photo['annotations'] as List?) ?? const [])
                            .whereType<Map<String, dynamic>>()
                            .toList();
                    return LayoutBuilder(
                      builder: (ctx, c) => Stack(
                        fit: StackFit.expand,
                        children: [
                          urls[path] != null
                              ? AppImage(url: urls[path]!, fit: BoxFit.cover)
                              : Container(color: AppColors.oak200),
                          for (var k = 0;
                              k < annotations.length;
                              k++) ...[
                            Builder(builder: (_) {
                              final px =
                                  (annotations[k]['x'] as num?)
                                      ?.toDouble();
                              final py =
                                  (annotations[k]['y'] as num?)
                                      ?.toDouble();
                              if (px == null || py == null) {
                                return const SizedBox.shrink();
                              }
                              return Positioned(
                                left: px * c.maxWidth - 13,
                                top: py * c.maxHeight - 13,
                                child: _Pin(number: k + 1),
                              );
                            }),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                if (!single) ...[
                  if (_index < photos.length - 1)
                    Positioned(
                      left: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _RailArrow(
                          icon: Icons.chevron_left,
                          onTap: () => _go(_index + 1),
                        ),
                      ),
                    ),
                  if (_index > 0)
                    Positioned(
                      right: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _RailArrow(
                          icon: Icons.chevron_right,
                          onTap: () => _go(_index - 1),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (!single) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'صورة ${formatCountAr(_index + 1)} من ${formatCountAr(photos.length)}',
                style: AppText.of(context).tiny
                    .copyWith(color: AppColors.disabledText),
              ),
              const Spacer(),
              for (var i = 0; i < photos.length; i++)
                Container(
                  width: i == _index ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsetsDirectional.only(start: 4),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? AppColors.primary
                        : AppColors.oak400,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        if (totalAnnotations == 0)
          Text('مفيش تعليقات على الصور في الأوضة دي.',
              style: AppText.of(context).tiny
                  .copyWith(color: AppColors.disabledText))
        else
          _PhotoAnnotations(photo: photos[_index]),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text('$number',
          style: AppText.of(context).tiny.copyWith(
              color: const Color(0xFFF6EEE0),
              fontWeight: FontWeight.w700)),
    );
  }
}

class _RailArrow extends StatelessWidget {
  const _RailArrow({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
    );
  }
}

class _PhotoAnnotations extends StatelessWidget {
  const _PhotoAnnotations({required this.photo});
  final Map<String, dynamic> photo;

  @override
  Widget build(BuildContext context) {
    final annotations = ((photo['annotations'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (annotations.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text('تعليقات على الصورة دي',
              style: AppText.of(context).tiny
                  .copyWith(color: AppColors.disabledText)),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < annotations.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text('${i + 1}',
                      style: AppText.of(context).tiny.copyWith(
                          color: const Color(0xFFF6EEE0),
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(annotations[i]['text'] as String? ?? '',
                          style: AppText.of(context).caption
                              .copyWith(color: AppColors.muted)),
                      Builder(builder: (_) {
                        final reply =
                            (annotations[i]['reply'] as String? ?? '')
                                .trim();
                        if (reply.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('ردك: $reply',
                              style: AppText.of(context).tiny.copyWith(
                                  color: AppColors.muted)),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Footer: reply hint line + chat/send + request quote
// ---------------------------------------------------------------------------

class _ReviewFooter extends ConsumerStatefulWidget {
  const _ReviewFooter({
    required this.requestId,
    required this.conversationId,
    required this.hasReplies,
    required this.onRequestQuote,
  });
  final String requestId;
  final String? conversationId;
  final bool hasReplies;
  final Future<void> Function() onRequestQuote;

  @override
  ConsumerState<_ReviewFooter> createState() => _ReviewFooterState();
}

class _ReviewFooterState extends ConsumerState<_ReviewFooter> {
  bool _sending = false;

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final sent = await ref
          .read(journeyRepositoryProvider)
          .sendReplies(widget.requestId);
      if (!mounted) return;
      if (sent > 0) {
        showAppToast(context, 'وصلت ردودك للفني');
      }
      ref.invalidate(_reviewProvider(widget.requestId));
    } catch (e) {
      logError('order_review_screen._ReviewFooter._send', e);
      if (mounted) showAppToast(context, 'حصلت مشكلة، جرّب تاني');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // fixed-height hint line so the buttons never shift
            SizedBox(
              height: 18,
              child: Center(
                child: widget.hasReplies
                    ? Text(
                        'الردود اللي بتحفظها على الملاحظات بتتبعت للفني كلها مرة واحدة',
                        textAlign: TextAlign.center,
                        style: AppText.of(context).tiny
                            .copyWith(color: AppColors.muted),
                      )
                    : null,
              ),
            ),
            Row(
              children: [
                AppButton(
                  label: 'افتح المحادثة مع الفني',
                  style: AppButtonStyle.outline,
                  icon: Icons.phone_outlined,
                  expand: false,
                  onPressed: () {
                    final id = widget.conversationId;
                    context.push(id != null ? '/chat/$id' : '/chat');
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: widget.hasReplies
                      ? AppButton(
                          label: 'إرسال تعليقي للفني',
                          isLoading: _sending,
                          onPressed: _send,
                        )
                      : const _DisabledSend(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'اطلب عرض سعر',
              style: AppButtonStyle.outline,
              icon: Icons.description_outlined,
              onPressed: () => widget.onRequestQuote(),
            ),
          ],
        ),
      ),
    );
  }
}

/// «إرسال تعليقي للفني» قبل أي رد محفوظ: باين بس مش زرار.
class _DisabledSend extends StatelessWidget {
  const _DisabledSend();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cardBottom,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('إرسال تعليقي للفني',
          style: AppText.of(context).caption.copyWith(
              color: AppColors.disabledText,
              fontWeight: FontWeight.w700)),
    );
  }
}

// ---------------------------------------------------------------------------
// Change-request card — unchanged feature, kept as-is
// ---------------------------------------------------------------------------

class _ChangeCard extends StatelessWidget {
  const _ChangeCard(
      {required this.change,
      required this.busy,
      required this.onRespond});
  final Map<String, dynamic> change;
  final bool busy;
  final Future<void> Function(String, bool) onRespond;

  @override
  Widget build(BuildContext context) {
    final state = change['state'] as String?;
    final (chip, fg, bg) = switch (state) {
      'accepted' => ('تم التعديل', AppColors.success, AppColors.successTint),
      'declined' => ('رجعنا للمقاس الأصلي', AppColors.muted, AppColors.cardTop),
      _ => ('مستني موافقتك', AppColors.warning, AppColors.warningTint),
    };
    final saving = change['saving_egp'] as num?;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: const Border(
            left: BorderSide(color: AppColors.accent, width: 3),
            top: BorderSide(color: AppColors.hairline),
            right: BorderSide(color: AppColors.hairline),
            bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('تغيير مطلوب', style: AppText.of(context).section),
              const Spacer(),
              JourneyChip(label: chip, fg: fg, bg: bg),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: 'هنغيّر المقاس من '),
              TextSpan(
                  text: change['from'] as String? ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: ' لـ '),
              TextSpan(
                  text: change['to'] as String? ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              if (saving != null) ...[
                const TextSpan(text: ' — هيوفّر '),
                TextSpan(
                    text: formatEgp(saving),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ]),
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted, height: 1.7),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.rowLine),
          const SizedBox(height: 6),
          Text('لو مش موافق مش هيتعمل أي تغيير والطلب يفضل زي ما هو.',
              style: AppText.of(context).tiny.copyWith(color: AppColors.disabledText)),
          if (state == 'pending' || state == null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: 'موافق على التعديل',
                    isLoading: busy,
                    onPressed: () =>
                        onRespond(change['id'] as String, true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'ارفض التعديل',
                    style: AppButtonStyle.outline,
                    onPressed: busy
                        ? () {}
                        : () =>
                            onRespond(change['id'] as String, false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
