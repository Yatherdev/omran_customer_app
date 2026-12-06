import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../data/execution_repository.dart';
import '../../../data/models.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/inputs.dart';

final _changesProvider = FutureProvider.family<List<ChangeRequest>, String>(
  (ref, requestId) =>
      ref.watch(executionRepositoryProvider).fetchChangeRequests(requestId),
);

String changeStatusLabel(String s) => switch (s) {
      'quoted' => 'مسعّر - مستني موافقتك',
      'approved' => 'موافق عليه',
      'rejected' => 'مرفوض',
      'applied' => 'اتنفذ',
      _ => 'بانتظار تسعير الخبير',
    };

/// C21 طلب تغيير بعد التعاقد [p38]: description + reference photos, expert
/// prices the impact, nothing executes before customer approval.
class ChangeRequestScreen extends ConsumerStatefulWidget {
  const ChangeRequestScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<ChangeRequestScreen> createState() =>
      _ChangeRequestScreenState();
}

class _ChangeRequestScreenState extends ConsumerState<ChangeRequestScreen> {
  final _desc = TextEditingController();
  final _picker = ImagePicker();
  final List<String> _photoPaths = [];
  final List<String> _photoPreviews = [];
  bool _saving = false;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    try {
      final files = await _picker.pickMultiImage(maxWidth: 1600);
      if (files.isEmpty) return;
      setState(() {});
      for (final f in files) {
        if (_photoPaths.length >= 4) break;
        final bytes = await f.readAsBytes();
        final path = await ref
            .read(executionRepositoryProvider)
            .uploadChangePhoto(bytes);
        if (!mounted) return;
        setState(() {
          _photoPaths.add(path);
          _photoPreviews.add(f.path);
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نفتح الصور')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final text = _desc.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب وصف التغيير')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(executionRepositoryProvider).createChangeRequest(
            requestId: widget.requestId,
            description: text,
            photoPaths: _photoPaths,
          );
      ref.invalidate(_changesProvider(widget.requestId));
      if (mounted) {
        setState(() {
          _saving = false;
          _desc.clear();
          _photoPaths.clear();
          _photoPreviews.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('طلب التغيير اتبعت، الخبير هيسعّره'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final changes = ref.watch(_changesProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('طلب تغيير')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إيه اللي عايز تغيره؟', style: AppText.section),
                const SizedBox(height: AppSpacing.x3),
                AppTextField(
                  controller: _desc,
                  label: 'وصف التغيير',
                  hint: 'مثال: لون الضلفة من جوز إلى بلوط فاتح',
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.x3),
                // Reference photos strip.
                Wrap(
                  spacing: AppSpacing.x2,
                  runSpacing: AppSpacing.x2,
                  children: [
                    for (var i = 0; i < _photoPreviews.length; i++)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              'file://${_photoPreviews[i]}',
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 72,
                                height: 72,
                                color: AppColors.oak200,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            child: GestureDetector(
                              onTap: () => setState(() {
                                _photoPaths.removeAt(i);
                                _photoPreviews.removeAt(i);
                              }),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: AppColors.clay700,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (_photoPaths.length < 4)
                      InkWell(
                        onTap: _addPhotos,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(12),
                            color: AppColors.oak100,
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  color: AppColors.oak600, size: 20),
                              Text('صور مرجعية', style: AppText.tiny),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x3),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.x3),
                  decoration: BoxDecoration(
                    color: AppColors.oak100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'الخبير هيحسب الأثر على السعر والمدة. التغيير مش بيتنفذ إلا بعد موافقتك.',
                    style: AppText.caption,
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                AppButton(
                  label: 'إرسال طلب التغيير',
                  isLoading: _saving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x5),

          changes.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (items) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('طلبات التغيير', style: AppText.section),
                  const SizedBox(height: AppSpacing.x3),
                  for (final c in items) ...[
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.x3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(c.description,
                                    style: AppText.bodyMedium),
                              ),
                              Text(
                                changeStatusLabel(c.status),
                                style: AppText.tiny.copyWith(
                                  color: c.status == 'rejected'
                                      ? AppColors.clay700
                                      : AppColors.sage700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.x1),
                          Text(
                            DateFormat('d MMM y', 'ar')
                                .format(DateTime.parse(c.createdAt)),
                            style: AppText.tiny,
                          ),
                          if (c.priceImpact != null ||
                              c.durationDays != null) ...[
                            const SizedBox(height: AppSpacing.x2),
                            Text(
                              [
                                if (c.priceImpact != null)
                                  'الأثر على السعر: +${NumberFormat('#,##0', 'en').format(c.priceImpact)} ج.م',
                                if (c.durationDays != null)
                                  'الأثر على المدة: +${c.durationDays} أيام',
                              ].join(' · '),
                              style: AppText.caption
                                  .copyWith(color: AppColors.textBrown),
                            ),
                          ],
                          if (c.staffNote?.isNotEmpty == true) ...[
                            const SizedBox(height: AppSpacing.x2),
                            Text(
                              'ملاحظة الخبير: ${c.staffNote}',
                              style: AppText.caption
                                  .copyWith(color: AppColors.textBrown),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x3),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.x6),
        ],
      ),
    );
  }
}
