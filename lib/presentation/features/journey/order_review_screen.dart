import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatters.dart';
import '../../../../data/journey_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live_refresh.dart';
import '../../widgets/overlays.dart';
import 'journey_shared.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';

final _reviewProvider =
    FutureProvider.family<Map<String, dynamic>, String>(
  (ref, id) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(journeyRepositoryProvider).review(id);
  },
);

/// /order/:id/review — the workshop's review + one change request.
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
      if (mounted) showAppToast(context, 'حصلت مشكلة، حاول تاني');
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
              child: const Text('ابعت'),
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
    return LiveRefresh(
      specs: [
        ('order_reviews', 'request_id', widget.requestId),
        ('order_change_requests', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(_reviewProvider(widget.requestId)),
      child: Scaffold(
      appBar: JourneyAppBar(
          title: 'مراجعة الفريق',
          reference: snap.value?['review']?['id'] as String?),
      body: snap.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
            title: 'مش قادرين نحمّل المراجعة',
            onRetry: () => ref.invalidate(_reviewProvider(widget.requestId))),
        data: (d) => _ReviewBody(
            data: d, requestId: widget.requestId,
            busy: _busy, onRespond: _respond),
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
      required this.onRespond});
  final Map<String, dynamic> data;
  final String requestId;
  final bool busy;
  final Future<void> Function(String, bool) onRespond;

  @override
  Widget build(BuildContext context) {
    final review = data['review'] as Map?;
    final changes = ((data['changes'] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    final pendingChanges =
        changes.where((c) => c['state'] == 'pending').toList();

    // NO REVIEW YET
    if (review == null) {
      final hours = data['turnaround_hours'] as String? ?? '48';
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الورشة لسه بتراجع طلبك', style: AppText.section),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'المراجعة بتاخد حوالي $hours ساعة. أول ما تخلص هتشوف ملاحظات الفريق هنا.',
                  style: AppText.bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final notes = (review['notes'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final state = changes.isEmpty
        ? null
        : (changes.any((c) => c['state'] == 'pending')
            ? 'pending'
            : changes.first['state'] as String?);
    final date = formatDateAr(review['reviewed_at'] as String?);
    final time = formatTimeAr(review['reviewed_at'] as String?);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              // reviewer card
              AppCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 13, vertical: 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        (review['reviewer_name'] as String? ?? '؟')
                            .characters.first,
                        style: AppText.caption.copyWith(
                            color: const Color(0xFFF6EEE0),
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(review['reviewer_name'] as String? ?? '',
                              style: AppText.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.heading)),
                          Text('راجع الطلب',
                              style: AppText.tiny
                                  .copyWith(color: AppColors.disabledText)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(date,
                            style: AppText.tiny.copyWith(
                                color: AppColors.disabledText)),
                        Text(time,
                            style: AppText.tiny.copyWith(
                                color: AppColors.disabledText)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              // notes
              JourneySectionHeader(
                  title: 'ملاحظات المراجعة',
                  note: '${formatCountAr(notes.length)} ملاحظات'),
              const SizedBox(height: AppSpacing.x2),
              AppCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 13, vertical: 4),
                child: Column(children: [
                  for (var i = 0; i < notes.length; i++)
                    _NoteRow(
                        text: notes[i]['body'] as String? ?? '',
                        last: i == notes.length - 1),
                ]),
              ),
              for (final c in changes) ...[
                const SizedBox(height: AppSpacing.x3),
                _ChangeCard(
                    change: c, busy: busy, onRespond: onRespond),
              ],
              const SizedBox(height: AppSpacing.x3),
              const JourneySectionHeader(title: 'إيه اللي جاي'),
              const SizedBox(height: AppSpacing.x2),
              Text(
                state == 'accepted'
                    ? 'الورشة هتجهّز عرض سعر جديد بالتعديل المعتمد وتبعتهولك.'
                    : 'لو وافقت هيتعمل التعديل ويجيلك عرض سعر جديد. لو رفضت هيفضل الطلب على المقاس الأصلي.',
                style: AppText.caption
                    .copyWith(color: AppColors.muted, height: 1.7),
              ),
            ],
          ),
        ),
        // pinned action bar — each change answers on its own card below
        if (pendingChanges.isEmpty && state == 'accepted')
          JourneyActionBar(children: [
            Expanded(
              child: AppButton(
                label: 'شوف عرض السعر',
                style: AppButtonStyle.outline,
                onPressed: () {
                  final offer = data['offer_id'];
                  if (offer != null) context.push('/quote/$offer');
                },
              ),
            ),
          ])
        else
          JourneyActionBar(children: [
            Expanded(
              child: AppButton(
                label: 'كلّم الورشة',
                style: AppButtonStyle.outline,
                onPressed: () => context.push('/chat'),
              ),
            ),
          ]),
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.text, required this.last});
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFEFE9E0))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle,
              size: 14, color: Color(0xFF3F6B4E)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: AppText.caption
                    .copyWith(color: AppColors.muted, height: 1.6)),
          ),
        ],
      ),
    );
  }
}

class _ChangeCard extends StatelessWidget {
  const _ChangeCard(
      {required this.change,
      required this.busy,
      required this.onRespond});
  final Map change;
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
              Text('تغيير مطلوب', style: AppText.section),
              const Spacer(),
              JourneyChip(label: chip, fg: fg, bg: bg),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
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
            style: AppText.caption
                .copyWith(color: AppColors.muted, height: 1.7),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: Color(0xFFEFE9E0)),
          const SizedBox(height: 6),
          Text('لو مش موافق مش هيتعمل أي تغيير والطلب يفضل زي ما هو.',
              style: AppText.tiny.copyWith(color: AppColors.disabledText)),
          if (state == 'pending' || state == null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: 'تمام، عدّلوا',
                    isLoading: busy,
                    onPressed: () =>
                        onRespond(change['id'] as String, true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'لا',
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
