// مش مستخدمة في الرحلة بعد التوحيد.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/feedback.dart';
import '../../widgets/app_image.dart';

class _ReviewItem {
  const _ReviewItem({required this.photo, required this.url});
  final RequestPhoto photo;
  final String url;
}

/// C17 Photo review [p25]: numbered grid of place photos with notes,
/// delete, and quality hint. Sending just returns to the summary -
/// photos already live in request_photos as kind=place.
class PhotoReviewScreen extends ConsumerStatefulWidget {
  const PhotoReviewScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<PhotoReviewScreen> createState() => _PhotoReviewScreenState();
}

class _PhotoReviewScreenState extends ConsumerState<PhotoReviewScreen> {
  List<_ReviewItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(requestRepositoryProvider);
      final catalog = ref.read(catalogRepositoryProvider);
      final photos = await repo.fetchPlacePhotos(widget.requestId);
      final items = <_ReviewItem>[
        for (final p in photos)
          _ReviewItem(
            photo: p,
            url: await catalog.signedUrl('request-media', p.storagePath),
          ),
      ];
      if (mounted) {
        setState(() {
          _items = items;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل الصور';
        });
      }
    }
  }

  Future<void> _noteDialog(_ReviewItem item) async {
    final controller = TextEditingController(text: item.photo.note ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعليق على الصورة'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'مثال: هنا هيتركب الدولاب',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (note != null) {
      await ref
          .read(requestRepositoryProvider)
          .updatePhotoNote(item.photo.id, note.isEmpty ? null : note);
      await _load();
    }
  }

  Future<void> _delete(_ReviewItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الصورة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(requestRepositoryProvider).deletePhoto(item.photo);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('صور الطلب (${_items.length})')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? AppErrorState(title: _error!, onRetry: _load)
          : _items.isEmpty
          ? const AppEmptyState(
              title: 'مفيش صور مكان لسه',
              message: 'افتح الكاميرا المرشدة وضيف صور',
            )
          : GridView.builder(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: AppSpacing.x2,
                crossAxisSpacing: AppSpacing.x2,
              ),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final item = _items[i];
                return GestureDetector(
                  onTap: () => _noteDialog(item),
                  onLongPress: () => _delete(item),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(url: item.url),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: AppColors.buttonBrown,
                            child: Text(
                              '${i + 1}',
                              style: AppText.tiny.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                        if (item.photo.note != null)
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              color: Colors.black54,
                              padding: const EdgeInsets.all(4),
                              child: Text(
                                item.photo.note!,
                                style: AppText.tiny.copyWith(
                                  color: AppColors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppButton(
            label: 'تم',
            onPressed: () => context.pop(),
          ),
        ),
      ),
    );
  }
}
