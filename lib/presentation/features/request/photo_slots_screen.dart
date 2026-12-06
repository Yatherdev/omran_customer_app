import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/enums.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/photo_slot.dart';

/// C24 Look photos by slot [p17]: slots come from category_photo_slots.
/// Photos upload to request-media right away; the upload queue with
/// retry/offline persistence lands in the hardening milestone.
class PhotoSlotsScreen extends ConsumerStatefulWidget {
  const PhotoSlotsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<PhotoSlotsScreen> createState() => _PhotoSlotsScreenState();
}

class _PhotoSlotsScreenState extends ConsumerState<PhotoSlotsScreen> {
  final _picker = ImagePicker();

  Map<String, dynamic>? _request;
  List<PhotoSlotDef> _slots = [];
  List<RequestPhoto> _photos = [];
  final Map<String, String> _signedUrls = {};
  final Set<String> _uploadingSlots = {};
  WorkType? _workType;
  String? _paintTier;
  bool _loading = true;
  String? _error;

  static const _paintTiers = [
    ('medium', 'متوسط'),
    ('premium', 'أعلى جودة'),
  ];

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
      final request = await repo.fetchRequest(widget.requestId);
      if (request == null) throw StateError('request gone');
      final categoryId = request['category_id'] as String?;
      final slots = categoryId == null
          ? <PhotoSlotDef>[]
          : await catalog.fetchPhotoSlots(categoryId);
      final photos = await repo.fetchPhotos(widget.requestId);

      // Signed URLs for remote thumbs (1h expiry, cached in state).
      final urls = <String, String>{};
      for (final p in photos) {
        urls[p.id] = await catalog.signedUrl('request-media', p.storagePath);
      }

      if (!mounted) return;
      setState(() {
        _request = request;
        _slots = slots;
        _photos = photos;
        _workType = WorkType.fromDb(request['work_type'] as String?);
        _paintTier = switch (request['work_subtype']) {
          'medium' || 'premium' => request['work_subtype'] as String,
          _ => null,
        };
        _signedUrls
          ..clear()
          ..addAll(urls);
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل الطلب، حاول تاني';
        });
      }
    }
  }

  List<SlotPhoto> _slotPhotos(String slotKey) {
    return [
      for (final p in _photos.where((p) => p.slotKey == slotKey))
        SlotPhoto(imageUrl: _signedUrls[p.id], note: p.note),
    ];
  }

  Future<void> _addPhotos(PhotoSlotDef slot, ImageSource source) async {
    List<XFile> picked;
    try {
      if (source == ImageSource.gallery) {
        picked = await _picker.pickMultiImage(
          maxWidth: 1920,
          imageQuality: 85,
        );
      } else {
        final f = await _picker.pickImage(
          source: source,
          maxWidth: 1920,
          imageQuality: 85,
        );
        picked = f == null ? const [] : [f];
      }
    } catch (_) {
      _toast('مش قادرين نفتح الصور');
      return;
    }
    if (picked.isEmpty || !mounted) return;

    setState(() => _uploadingSlots.add(slot.key));
    var failures = 0;
    for (final file in picked) {
      try {
        final bytes = await file.readAsBytes();
        await ref
            .read(requestRepositoryProvider)
            .addPhoto(
              requestId: widget.requestId,
              slotKey: slot.key,
              bytes: bytes,
            );
      } catch (_) {
        failures++;
      }
    }
    await _load();
    if (mounted) {
      setState(() => _uploadingSlots.remove(slot.key));
      if (failures > 0) _toast('بعض الصور مترفعتش، حاول تاني');
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _chooseSource(PhotoSlotDef slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('الكاميرا'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('المعرض'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) _addPhotos(slot, source);
  }

  Future<void> _photoActions(RequestPhoto photo, PhotoSlotDef slot) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.notes_outlined),
              title: const Text('إضافة ملاحظة'),
              onTap: () => Navigator.pop(ctx, 'note'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.clay700),
              title: const Text('حذف الصورة'),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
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
        await ref.read(requestRepositoryProvider).deletePhoto(photo);
        await _load();
      }
    } else {
      final controller = TextEditingController(text: photo.note ?? '');
      final note = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('ملاحظة: ${slot.labelAr}'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'مثال: عايزه زي ده بس بدون الجزيرة'),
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
            .updatePhotoNote(photo.id, note.isEmpty ? null : note);
        await _load();
      }
    }
  }

  bool get _canContinue {
    // Work type is required (painting also needs a quality tier);
    // required slots need at least one photo each.
    final typeOk = _workType != null &&
        (_workType != WorkType.painting || _paintTier != null);
    return typeOk &&
        _slots
            .where((s) => s.isRequired)
            .every((s) => _photos.any((p) => p.slotKey == s.key));
  }

  Future<void> _saveWorkType() async {
    final type = _workType;
    if (type == null) return;
    await ref.read(requestRepositoryProvider).saveWorkType(
          widget.requestId,
          workType: type.dbValue,
          subtype: type == WorkType.painting ? _paintTier : null,
        );
  }

  Future<void> _next() async {
    try {
      await _saveWorkType();
    } catch (_) {
      _toast('حصلت مشكلة، حاول تاني');
      return;
    }
    if (!mounted) return;
    // Painting requests have no material catalog: skip to details.
    if (_workType == WorkType.painting) {
      context.push('/request/${widget.requestId}/details');
    } else {
      context.push('/request/${widget.requestId}/factory');
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryName =
        (_request?['categories'] as Map?)?['name_ar'] as String? ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text('شكل اللي عايزه${categoryName.isEmpty ? '' : ' · $categoryName'}'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? AppErrorState(title: _error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                Text(
                  'الخانات بتتغير حسب القسم. ارفع صورة أو أكتر لكل خانة',
                  style: AppText.caption,
                ),
                const SizedBox(height: AppSpacing.x4),
                _WorkTypePicker(
                  workType: _workType,
                  paintTier: _paintTier,
                  onChanged: (t) => setState(() => _workType = t),
                  onTierChanged: (t) => setState(() => _paintTier = t),
                ),
                const SizedBox(height: AppSpacing.x4),
                for (final slot in _slots) ...[
                  PhotoSlot(
                    label: slot.labelAr,
                    hint: slot.hintAr,
                    isRequired: slot.isRequired,
                    photos: _slotPhotos(slot.key),
                    onAdd: _uploadingSlots.contains(slot.key)
                        ? null
                        : () => _chooseSource(slot),
                    onPhotoTap: (i) {
                      final photo = _photos
                          .where((p) => p.slotKey == slot.key)
                          .elementAt(i);
                      _photoActions(photo, slot);
                    },
                  ),
                  const SizedBox(height: AppSpacing.x3),
                ],
                const SizedBox(height: AppSpacing.x2),
                AppButton(
                  label: _workType == WorkType.painting
                      ? 'التالي: التفاصيل'
                      : 'التالي: اختار الخامات',
                  onPressed: _canContinue ? _next : null,
                ),
                if (!_canContinue)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.x2),
                    child: Text(
                      _workType == null
                          ? 'اختار نوع الشغل الأول'
                          : _workType == WorkType.painting && _paintTier == null
                              ? 'اختار فئة الدهان'
                              : 'لازم ترفع صورة واحدة على الأقل في الخانات المطلوبة',
                      style: AppText.caption.copyWith(color: AppColors.clay700),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: _uploadingSlots.isNotEmpty
          ? const LinearProgressIndicator()
          : null,
    );
  }
}

/// Work type picker at the top of C24: «كونتر» or «كبس ودهانات» (one
/// option that expands to upholstery/painting). Painting picks a quality
/// tier instead of a material catalog and skips to details.
class _WorkTypePicker extends StatelessWidget {
  const _WorkTypePicker({
    required this.workType,
    required this.paintTier,
    required this.onChanged,
    required this.onTierChanged,
  });

  final WorkType? workType;
  final String? paintTier;
  final ValueChanged<WorkType?> onChanged;
  final ValueChanged<String?> onTierChanged;

  bool get _softSelected =>
      workType == WorkType.upholstery || workType == WorkType.painting;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('نوع الشغل', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            children: [
              ChoiceChip(
                label: const Text('كونتر'),
                selected: workType == WorkType.counter,
                onSelected: (sel) =>
                    onChanged(sel ? WorkType.counter : null),
              ),
              ChoiceChip(
                label: const Text('كبس ودهانات'),
                selected: _softSelected,
                onSelected: (sel) =>
                    onChanged(sel ? WorkType.upholstery : null),
              ),
            ],
          ),
          if (_softSelected) ...[
            const SizedBox(height: AppSpacing.x3),
            Wrap(
              spacing: AppSpacing.x2,
              children: [
                ChoiceChip(
                  label: const Text('قماش'),
                  selected: workType == WorkType.upholstery,
                  onSelected: (_) => onChanged(WorkType.upholstery),
                ),
                ChoiceChip(
                  label: const Text('دهانات'),
                  selected: workType == WorkType.painting,
                  onSelected: (_) => onChanged(WorkType.painting),
                ),
              ],
            ),
          ],
          if (workType == WorkType.painting) ...[
            const SizedBox(height: AppSpacing.x3),
            Text('فئة الدهان', style: AppText.bodyMedium),
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              children: [
                for (final (code, label) in _PhotoSlotsScreenState._paintTiers)
                  ChoiceChip(
                    label: Text(label),
                    selected: paintTier == code,
                    onSelected: (sel) =>
                        onTierChanged(sel ? code : null),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
