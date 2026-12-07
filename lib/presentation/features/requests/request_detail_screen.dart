import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/enums.dart' show paintTierLabel;
import '../../../data/catalog_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/app_image.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/overlays.dart';
import 'requests_screen.dart' show myRequestsProvider, requestStatusLabel;

final _requestDetailProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, requestId) =>
      ref.watch(requestRepositoryProvider).fetchRequest(requestId),
);

/// Reference photos for the request, with signed display URLs.
final _photosProvider = FutureProvider.family<List<({RequestPhoto photo, String url})>, String>(
  (ref, requestId) async {
    final repo = ref.watch(requestRepositoryProvider);
    final catalog = ref.watch(catalogRepositoryProvider);
    final photos = await repo.fetchPhotos(requestId);
    final out = <({RequestPhoto photo, String url})>[];
    for (final p in photos) {
      if (p.kind == 'expert_request') continue;
      try {
        final url = await catalog.signedUrl('request-media', p.storagePath);
        out.add((photo: p, url: url));
      } catch (_) {
        // Skip photos whose URL cannot be signed.
      }
    }
    return out;
  },
);

/// Quote + contract presence for the action buttons on the detail screen.
final _extrasProvider = FutureProvider.family<
    ({bool hasQuote, String? quoteVersionId, String? contractStatus, String? conversationId}), String>(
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
      quoteVersionId: quote?.version.id,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(category, style: AppText.section),
                              const SizedBox(height: 4),
                              Text(
                                'نوع الشغل: ${_workTypeLabel(r['work_type'] as String?)}'
                                '${(r['work_subtype'] as String?)?.isNotEmpty == true ? ' · ${paintTierLabel(r['work_subtype'] as String?)}' : ''}'
                                '${createdAt != null ? ' · ${DateFormat('d MMM yyyy', 'ar').format(createdAt)}' : ''}',
                                style: AppText.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        _StatusPill(label: requestStatusLabel(status)),
                      ],
                    ),
                    if (!rejected && status != 'cancelled') ...[
                      const SizedBox(height: 18),
                      _RequestTimeline(status: status),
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
              _RequestPhotosCard(requestId: widget.requestId, status: status),
              const SizedBox(height: AppSpacing.x3),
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
              if (_canCancel(status)) ...[
                const SizedBox(height: AppSpacing.x4),
                _CancelRequestButton(requestId: widget.requestId),
              ],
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
      if (extras.hasQuote && extras.quoteVersionId != null)
        AppButton(
          label: 'عرض السعر',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/quote/${extras.quoteVersionId}'),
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

/// Photo management on the detail page — thumbnail grid with add/delete
/// while the request is still pre-contract.
bool _photosEditable(String status) => const {
      'draft',
      'submitted',
      'in_review',
      'awaiting_customer',
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'rejected',
    }.contains(status);

class _RequestPhotosCard extends ConsumerWidget {
  const _RequestPhotosCard({required this.requestId, required this.status});

  final String requestId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_photosProvider(requestId));
    final editable = _photosEditable(status);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('الصور', style: AppText.section),
              ),
              if (editable)
                GestureDetector(
                  onTap: () => _addPhoto(context, ref),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_a_photo_outlined,
                        size: 18, color: AppColors.primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('تعذر تحميل الصور', style: AppText.caption),
            data: (items) {
              if (items.isEmpty && !editable) {
                return Text('لا توجد صور مرفوعة', style: AppText.caption);
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: items.length + (editable ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= items.length) {
                    return _AddTile(onTap: () => _addPhoto(context, ref));
                  }
                  final item = items[i];
                  return _PhotoThumb(
                    item: item,
                    editable: editable,
                    requestId: requestId,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;
    final bytes = await picked.readAsBytes();
    try {
      await ref.read(requestRepositoryProvider).addPhoto(
            requestId: requestId,
            slotKey: 'extra',
            bytes: bytes,
            kind: 'reference',
          );
      ref.invalidate(_photosProvider(requestId));
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'تعذر رفع الصورة');
      }
    }
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 22, color: AppColors.primary),
            SizedBox(height: 4),
            Text('أضف', style: TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumb extends ConsumerWidget {
  const _PhotoThumb({
    required this.item,
    required this.editable,
    required this.requestId,
  });

  final ({RequestPhoto photo, String url}) item;
  final bool editable;
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AppImage(url: item.url, fit: BoxFit.cover),
        ),
        if (editable)
          Positioned(
            top: 4,
            left: 4,
            child: GestureDetector(
              onTap: () => _confirmDelete(context, ref),
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline,
                    size: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الصورة'),
        content: const Text('هل تريد حذف هذه الصورة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(item.photo);
      ref.invalidate(_photosProvider(requestId));
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'تعذر حذف الصورة');
      }
    }
  }
}

bool _canCancel(String status) => const {
      'draft',
      'submitted',
      'in_review',
      'awaiting_customer',
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'rejected',
    }.contains(status);

class _CancelRequestButton extends ConsumerWidget {
  const _CancelRequestButton({required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _confirm(context, ref),
        icon: const Icon(Icons.cancel_outlined, size: 18),
        label: const Text('إلغاء الطلب'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: const Text('هل أنت متأكد من إلغاء هذا الطلب؟ لا يمكن التراجع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إلغاء الطلب',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(requestRepositoryProvider).cancelRequest(requestId);
      ref.invalidate(_requestDetailProvider(requestId));
      ref.invalidate(_extrasProvider(requestId));
      ref.invalidate(myRequestsProvider);
      if (context.mounted) {
        showAppToast(context, 'تم إلغاء الطلب');
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'تعذر إلغاء الطلب');
      }
    }
  }
}

/// Gold status pill used in the detail header (variant-B style).
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: AppColors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 4-step lifecycle timeline inside the detail header card.
class _RequestTimeline extends StatelessWidget {
  const _RequestTimeline({required this.status});

  final String status;

  static const _steps = [
    'استلام الطلب',
    'عرض السعر',
    'توقيع العقد',
    'الإنتاج والتسليم',
  ];

  /// Index of the step currently in progress; steps before it are done.
  static int _currentIndex(String status) => switch (status) {
        'draft' => 0,
        'submitted' || 'in_review' || 'awaiting_customer' => 1,
        'quoted' ||
        'negotiating' ||
        'verification_requested' ||
        'awaiting_contract' =>
          2,
        'contracted' || 'in_production' || 'ready_for_delivery' => 3,
        'delivered' || 'closed' => 4,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final current = _currentIndex(status);
    return Column(
      children: [
        for (var i = 0; i < _steps.length; i++)
          _TimelineRow(
            title: _steps[i],
            done: i < current,
            current: i == current && current < _steps.length,
            last: i == _steps.length - 1,
          ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.done,
    required this.current,
    required this.last,
  });

  final String title;
  final bool done;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final nodeColor = done || current ? AppColors.primary : AppColors.hairline;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor,
                    border: current
                        ? Border.all(color: AppColors.accentGold, width: 3)
                        : null,
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 9, color: Colors.white)
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? AppColors.primary : AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16),
              child: Text(
                title,
                style: AppText.bodyMedium.copyWith(
                  color: done || current ? AppColors.heading : AppColors.muted,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
