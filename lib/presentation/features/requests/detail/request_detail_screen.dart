import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/request_repository.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/common.dart';
import '../../../widgets/feedback.dart';
import '../requests_screen.dart' show myRequestsProvider;
import 'action_buttons.dart';
import 'cancel_button.dart';
import 'detail_data.dart';
import 'detail_header.dart';
import 'journey_timeline.dart';
import 'photos_card.dart';
import 'summary_card.dart';

/// Statuses where the photos grid is replaced by the order summary card.
bool _showsSummary(String status) => const {
      'awaiting_contract',
      'contracted',
      'in_production',
      'ready_for_delivery',
      'delivered',
      'closed',
      'cancelled',
    }.contains(status);

/// Request detail reached from C19. Header card carries the journey
/// timeline; completed stages deep-link into their detail pages.
class RequestDetailScreen extends ConsumerStatefulWidget {
  const RequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<RequestDetailScreen> createState() =>
      _RequestDetailScreenState();
}

class _RequestDetailScreenState extends ConsumerState<RequestDetailScreen> {
  bool _resubmitting = false;

  Future<void> _resubmit() async {
    setState(() => _resubmitting = true);
    try {
      await ref.read(requestRepositoryProvider).submit(widget.requestId);
      ref.invalidate(requestDetailProvider(widget.requestId));
      ref.invalidate(myRequestsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتبعت تاني للخبير')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('مفيش حاجة اتغيرت، عدّل الصور أو التفاصيل الأول'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resubmitting = false);
    }
  }

  /// Journey stage → destination. Only stages with a real page are wired.
  void _onStageTap(int stage, String status, RequestExtras? extras) {
    switch (stage) {
      case 2:
        final v = extras?.quoteVersionId;
        if (v != null) context.push('/quote/$v');
      case 3:
        if (extras?.contractStatus != null) {
          context.push('/request/${widget.requestId}/contract');
        }
      case 4:
        if (status == 'in_production' || status == 'ready_for_delivery') {
          context.push('/request/${widget.requestId}/production');
        } else if (status == 'delivered' || status == 'closed') {
          context.push('/request/${widget.requestId}/delivery');
        } else if (status == 'contracted') {
          context.push('/request/${widget.requestId}/payments');
        }
    }
  }

  Set<int> _interactiveStages(String status, RequestExtras? extras) {
    final stages = <int>{};
    if (JourneyTimeline.reached(2, status) && extras?.quoteVersionId != null) {
      stages.add(2);
    }
    if (JourneyTimeline.reached(3, status) &&
        extras?.contractStatus != null) {
      stages.add(3);
    }
    if (JourneyTimeline.reached(4, status) &&
        const {
          'contracted',
          'in_production',
          'ready_for_delivery',
          'delivered',
          'closed',
        }.contains(status)) {
      stages.add(4);
    }
    return stages;
  }

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(requestDetailProvider(widget.requestId));
    final extras = ref.watch(requestExtrasProvider(widget.requestId)).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: request.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الطلب',
          onRetry: () =>
              ref.invalidate(requestDetailProvider(widget.requestId)),
        ),
        data: (r) {
          if (r == null) {
            return const AppEmptyState(title: 'الطلب مش موجود');
          }
          final status = r['status'] as String? ?? 'draft';
          final isDraft = status == 'draft' || (r['draft'] as bool? ?? true);
          final rejected = status == 'rejected';
          final reason = r['rejection_reason'] as String?;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              DetailHeaderCard(
                request: r,
                status: status,
                onStageTap: (stage) => _onStageTap(stage, status, extras),
                interactiveStages: _interactiveStages(status, extras),
              ),
              if (rejected && (reason?.isNotEmpty ?? false)) ...[
                const SizedBox(height: AppSpacing.x3),
                AppCard(
                  color: AppColors.clay100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الخبير محتاج تعديل', style: AppText.section),
                      const SizedBox(height: AppSpacing.x2),
                      Text(reason!, style: AppText.bodyMedium),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.x4),
              if (_showsSummary(status))
                OrderSummaryCard(request: r, status: status)
              else
                RequestPhotosCard(
                  requestId: widget.requestId,
                  status: status,
                ),
              const SizedBox(height: AppSpacing.x3),
              RequestActionButtons(
                requestId: widget.requestId,
                status: status,
              ),
              const SizedBox(height: AppSpacing.x6),
              if (isDraft)
                AppButton(
                  label: 'كمّل الطلب',
                  onPressed: () =>
                      context.push('/request/${widget.requestId}/photos'),
                )
              else if (rejected) ...[
                AppButton(
                  label: 'عدّل الصور والتفاصيل',
                  onPressed: () =>
                      context.push('/request/${widget.requestId}/photos'),
                ),
                const SizedBox(height: AppSpacing.x2),
                AppButton(
                  label: 'أعد إرسال الطلب',
                  style: AppButtonStyle.outline,
                  isLoading: _resubmitting,
                  onPressed: _resubmit,
                ),
              ] else
                Text(
                  'الطلب عند الخبير. أي تحديث هيجيلك هنا وفي المحادثات.',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
              if (canCancelRequest(status)) ...[
                const SizedBox(height: AppSpacing.x4),
                CancelRequestButton(requestId: widget.requestId),
              ],
            ],
          );
        },
      ),
    );
  }
}
