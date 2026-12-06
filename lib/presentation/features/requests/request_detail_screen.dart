import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/enums.dart' show paintTierLabel;
import '../../../data/chat_repository.dart';
import '../../../data/quote_repository.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import 'requests_screen.dart' show myRequestsProvider, requestStatusLabel;

final _requestDetailProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, requestId) =>
      ref.watch(requestRepositoryProvider).fetchRequest(requestId),
);

/// Quote + contract presence for the action buttons on the detail screen.
final _extrasProvider = FutureProvider.family<
    ({bool hasQuote, String? contractStatus, String? conversationId}), String>(
  (ref, requestId) async {
    final repo = ref.watch(quoteRepositoryProvider);
    final chat = ref.watch(chatRepositoryProvider);
    final quote = await repo.fetchQuoteForRequest(requestId);
    final contract = await repo.fetchContractForRequest(requestId);
    String? convId;
    try {
      convId = await chat.openRequestChat(requestId);
    } catch (_) {
      convId = null;
    }
    return (
      hasQuote: quote != null && quote.version.status != 'draft',
      contractStatus: contract?.status,
      conversationId: convId,
    );
  },
);

/// Request detail reached from C19. Shows status, work type, and — for
/// rejected requests — the expert's reason plus resubmit/edit actions.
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
      ref.invalidate(_requestDetailProvider(widget.requestId));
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

  String _workTypeLabel(String? v) => switch (v) {
        'counter' => 'كونتر',
        'upholstery' => 'كبس',
        'painting' => 'دهانات',
        _ => '-',
      };

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(_requestDetailProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: request.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الطلب',
          onRetry: () =>
              ref.invalidate(_requestDetailProvider(widget.requestId)),
        ),
        data: (r) {
          if (r == null) {
            return const AppEmptyState(title: 'الطلب مش موجود');
          }
          final status = r['status'] as String? ?? 'draft';
          final isDraft = status == 'draft' || (r['draft'] as bool? ?? true);
          final rejected = status == 'rejected';
          final category =
              (r['categories'] as Map?)?['name_ar'] as String? ?? 'طلب';
          final createdAt = DateTime.tryParse(
            r['created_at'] as String? ?? '',
          );
          final reason = r['rejection_reason'] as String?;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(category, style: AppText.section),
                        ),
                        Text(
                          requestStatusLabel(status),
                          style: AppText.caption.copyWith(
                            color: rejected
                                ? AppColors.clay700
                                : AppColors.sage700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'نوع الشغل: ${_workTypeLabel(r['work_type'] as String?)}'
                      '${(r['work_subtype'] as String?)?.isNotEmpty == true ? ' · ${paintTierLabel(r['work_subtype'] as String?)}' : ''}',
                      style: AppText.bodyMedium,
                    ),
                    if (createdAt != null) ...[
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        DateFormat('d MMM yyyy', 'ar').format(createdAt),
                        style: AppText.caption,
                      ),
                    ],
                  ],
                ),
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
              _ActionButtons(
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
            ],
          );
        },
      ),
    );
  }
}

/// Context actions on the request detail: quote, contract, expert notes,
/// chat - shown only when the matching object exists.
class _ActionButtons extends ConsumerWidget {
  const _ActionButtons({required this.requestId, required this.status});

  final String requestId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final extras = ref.watch(_extrasProvider(requestId)).valueOrNull;
    if (extras == null) return const SizedBox.shrink();

    final children = <Widget>[
      if (extras.conversationId != null)
        AppButton(
          label: 'راسل الخبير',
          style: AppButtonStyle.outline,
          onPressed: () =>
              context.push('/chat/${extras.conversationId}'),
        ),
      if (status == 'awaiting_customer')
        AppButton(
          label: 'ملاحظات الخبير',
          onPressed: () => context.push('/request/$requestId/notes'),
        ),
      if (extras.hasQuote)
        AppButton(
          label: 'عرض السعر',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/request/$requestId/quote'),
        ),
      if (extras.contractStatus == 'sent' ||
          extras.contractStatus == 'approved_electronically' ||
          extras.contractStatus == 'signed_in_person')
        AppButton(
          label: 'العقد',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/request/$requestId/contract'),
        ),
      if (extras.contractStatus == 'sent' ||
          extras.contractStatus == 'approved_electronically' ||
          extras.contractStatus == 'signed_in_person' ||
          status == 'contracted' ||
          status == 'in_production' ||
          status == 'ready_for_delivery' ||
          status == 'delivered') ...[
        if (status == 'contracted' ||
            status == 'in_production' ||
            status == 'ready_for_delivery' ||
            status == 'delivered') ...[
          AppButton(
            label: 'الدفعات',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/payments'),
          ),
          AppButton(
            label: 'حجز موعد',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/book'),
          ),
          AppButton(
            label: 'طلب تغيير',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/change'),
          ),
          AppButton(
            label: 'بدائل الخامات',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/alternatives'),
          ),
        ],
        if (status == 'in_production' || status == 'ready_for_delivery') ...[
          AppButton(
            label: 'متابعة التصنيع',
            onPressed: () => context.push('/request/$requestId/production'),
          ),
        ],
        if (status == 'delivered') ...[
          AppButton(
            label: 'الاستلام والضمان',
            onPressed: () => context.push('/request/$requestId/delivery'),
          ),
          AppButton(
            label: 'شكوى أو صيانة',
            style: AppButtonStyle.outline,
            onPressed: () => context.push(
              '/account/complaint?kind=صيانة&request=$requestId',
            ),
          ),
        ],
      ],
    ];

    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.x2),
          children[i],
        ],
      ],
    );
  }
}
