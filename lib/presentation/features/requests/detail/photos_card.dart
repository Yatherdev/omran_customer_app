import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/common.dart';
import '../../../widgets/overlays.dart';
import 'detail_data.dart' show requestPhotosProvider;

/// Photo management on the detail page — thumbnail grid with add/delete
/// while the request is still pre-contract.
bool photosEditable(String status) => const {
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

class RequestPhotosCard extends ConsumerWidget {
  const RequestPhotosCard({
    super.key,
    required this.requestId,
    required this.status,
  });

  final String requestId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(requestPhotosProvider(requestId));
    final editable = photosEditable(status);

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
      ref.invalidate(requestPhotosProvider(requestId));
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
      ref.invalidate(requestPhotosProvider(requestId));
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'تعذر حذف الصورة');
      }
    }
  }
}
