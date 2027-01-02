import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/ops_config.dart';
import '../../../data/inspection_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../core/pin_math.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../../../widgets/omran_surfaces.dart';
import 'journey_shared.dart';
import 'order_review_controller.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../widgets/app_photo_viewer.dart';
import '../../../widgets/app_refresh.dart';
import '../../../core/json_num.dart';
import '../../../core/app_failure.dart';

part 'order_review_notes.dart';
part 'order_review_photos.dart';

/// قيمة العدّاد: «—» بدل صفر، عشان الخانة ما تطلعش نقطة أو فاضية.
String _countOrDash(int n, AppFormats f) => n > 0 ? f.digits(n) : '—';

/// /order/:id/review — «المراجعة الفنية»: the technician's review grouped by
/// room, with per-photo pins and the customer's replies.
class OrderReviewScreen extends ConsumerStatefulWidget {
  const OrderReviewScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends ConsumerState<OrderReviewScreen> {
  bool get _busy => ref.watch(orderReviewFlowProvider(widget.requestId)).busy;

  Future<void> _respond(String changeId, bool accept) async {
    String? note;
    if (!accept) {
      note = await _askNote();
      if (note == null) return; // العميل قفل الدايلوج
    }
    final failure = await ref
        .read(orderReviewFlowProvider(widget.requestId).notifier)
        .respondToChange(changeId, accept, note: note);
    if (!mounted) return;
    if (failure != null) showOmranToast(context, failure.message);
  }

  /// «اطلب عرض سعر» — يقفل مرحلة المراجعة عشان الفني يكتب العرض.
  Future<void> _requestQuote() async {
    if (_busy) return;
    final error = await ref
        .read(orderReviewFlowProvider(widget.requestId).notifier)
        .requestQuote();
    if (!mounted) return;
    if (error != null) {
      showOmranToast(context, error);
    } else {
      showOmranToast(
        context,
        AppLocalizations.of(context).reviewQuoteRequested,
      );
      context.pop();
    }
  }

  Future<String?> _askNote() async {
    final note = await showOmranPrompt(
      context,
      title: AppLocalizations.of(context).whyNotApproving,
      hint: AppLocalizations.of(context).writeWhatIsOff,
      confirmLabel: AppLocalizations.of(context).sendReply,
    );
    return note;
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(orderReviewProvider(widget.requestId));
    return LiveRefresh(
      specs: [
        ('order_reviews', 'request_id', widget.requestId),
        ('order_review_notes', null, null),
        ('order_review_note_replies', null, null),
        ('request_photos', null, null),
        ('order_change_requests', 'request_id', widget.requestId),
        ('requests', 'id', widget.requestId),
      ],
      onEvent: () => ref.invalidate(orderReviewProvider(widget.requestId)),
      child: Scaffold(
        appBar: JourneyAppBar(
          // الهيدر على السلم: العنوان ٢٠/٧٠٠ والرقم تحته في نفس البلوك،
          // ومحاذاة للبداية. السطر الفرعي اتشال لأنه كان بيكرر عدد القطع
          // والصور اللي في الكارت تحت، والجملة نفسها موجودة في صف «المراجعة».
          stacked: true,
          title: AppLocalizations.of(context).technicalReview,
          reference: AppLocalizations.of(
            context,
          ).requestNumberRef(ltrIsolate(orderRef(widget.requestId))),
        ),
        body: AppRefresh(
          onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
            orderReviewProvider(widget.requestId),
          ]),
          child: snap.when(
            loading: () => AppLoadingBar(
              label: AppLocalizations.of(context).loadingReview,
              onRetry: () =>
                  ref.invalidate(orderReviewProvider(widget.requestId)),
            ),
            error: (e, __) => AppErrorState(
              failure: failureFrom(e, operation: 'load_review'),
              title: AppLocalizations.of(context).cannotLoadReview,
              onRetry: () =>
                  ref.invalidate(orderReviewProvider(widget.requestId)),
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
  String _waitingLine(AppLocalizations l10n) {
    final hours = parseConfigCount(data['turnaround_hours']) ?? turnaroundHours;
    if (hours == null) {
      return l10n.reviewInProgressBody;
    }
    return l10n.reviewTakesAbout(
      '${hoursPhraseFor(AppFormats.of(l10n.localeName), hours)} ',
    );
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
                OmranStatusPill(
                  label: AppLocalizations.of(context).underReview,
                  tone: OmranPillTone.warm,
                ),
                const SizedBox(height: AppSpace.x2),
                Text(
                  AppLocalizations.of(context).workshopStillReviewing,
                  style: section,
                ),
                const SizedBox(height: AppSpace.x2),
                Text(
                  _waitingLine(AppLocalizations.of(context)),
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
                  doneLabel: tight
                      ? AppLocalizations.of(context).stageReceived
                      : AppLocalizations.of(context).stageReceivedBody,
                  currentLabel: tight
                      ? AppLocalizations.of(context).technicalReview
                      : AppLocalizations.of(context).technicalReview,
                  nextLabel: tight
                      ? AppLocalizations.of(context).stageQuote
                      : AppLocalizations.of(context).stageQuoteBody,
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
                  Text(
                    AppLocalizations.of(context).whatWeGotFromYou,
                    style: section,
                  ),
                  const SizedBox(height: AppSpace.x2),
                  Row(
                    children: [
                      OmranStatTile(
                        value: _countOrDash(
                          rooms.length,
                          AppFormats.of(AppLocalizations.of(context).localeName),
                        ),
                        label: AppLocalizations.of(context).countPiece(
                            rooms.length,
                            AppFormats.of(
                                AppLocalizations.of(context).localeName)),
                      ),
                      const SizedBox(width: AppSpace.s7),
                      OmranStatTile(
                        value: _countOrDash(
                          photos,
                          AppFormats.of(AppLocalizations.of(context).localeName),
                        ),
                        label: AppLocalizations.of(context).photosLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x1),
                  OmranKeyValueRow(
                    label: AppLocalizations.of(context).technicalReview,
                    value: AppLocalizations.of(context).reviewBeforeProduction,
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
                Text(
                  AppLocalizations.of(context).whatComesNext,
                  style: section,
                ),
                const SizedBox(height: AppSpace.x2),
                OmranNextStepRow(
                  index: AppFormats.of(
                    AppLocalizations.of(context).localeName,
                  ).digits(1),
                  text: AppLocalizations.of(context).reviewStep1,
                ),
                OmranNextStepRow(
                  index: AppFormats.of(
                    AppLocalizations.of(context).localeName,
                  ).digits(2),
                  text: AppLocalizations.of(context).reviewStep2,
                ),
                OmranNextStepRow(
                  index: AppFormats.of(
                    AppLocalizations.of(context).localeName,
                  ).digits(3),
                  text: AppLocalizations.of(context).reviewStep3,
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x3),
          Text(
            AppLocalizations.of(context).notifyWhenReviewDone,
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
                        AppLocalizations.of(context).reviewDoneNoNotes,
                        style: AppText.of(
                          context,
                        ).sectionTitle.copyWith(color: AppColors.heading),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      Text(
                        AppLocalizations.of(context).expertReviewedNoChanges,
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
                const Icon(
                  Icons.verified_outlined,
                  size: AppIconSize.base,
                  color: AppColors.sage600,
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).inspectionDone,
                    style: text.cardTitle.copyWith(color: AppColors.heading),
                  ),
                ),
              ],
            ),
            if (day != null) ...[
              const SizedBox(height: AppSpace.s4),
              Text(
                AppLocalizations.of(context).dayLabel(
                  AppFormats.of(
                    AppLocalizations.of(context).localeName,
                  ).date(day),
                ),
                style: text.caption.copyWith(color: AppColors.muted),
              ),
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
