// مش مستخدمة في الرحلة بعد التوحيد.
// SCREEN 1 — صورك
// Replaces the slot-based screen of the same name: the design has no slots,
// only one strip of up to eight numbered reference photos.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_confirm_dialog.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import '../../../widgets/app_toast.dart';
import '../../../core/error_log.dart';

class PhotoSlotsScreen extends ConsumerStatefulWidget {
  const PhotoSlotsScreen({super.key, this.requestId});

  /// Null until the draft exists: the design creates the draft on the first
  /// successful upload, so the screen opens without an id.
  final String? requestId;

  @override
  ConsumerState<PhotoSlotsScreen> createState() => _PhotoSlotsScreenState();
}

class _PhotoSlotsScreenState extends ConsumerState<PhotoSlotsScreen> {
  static const _max = 8;

  final _picker = ImagePicker();
  final List<XFile> _local = [];
  final Map<String, String> _urls = {};
  List<RequestPhoto> _photos = [];
  String? _requestId;
  bool _loading = true;
  bool _busy = false;
  bool _offline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _requestId = widget.requestId;
    _load();
  }

  int get _count => _photos.length + _local.length;
  bool get _full => _count >= _max;

  Future<void> _load() async {
    if (_requestId == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final photos = await ref.read(requestRepositoryProvider).fetchPhotos(_requestId!);
      final urls = <String, String>{};
      for (final p in photos) {
        urls[p.id] = await ref.read(catalogRepositoryProvider).signedUrl('request-media', p.storagePath);
      }
      if (!mounted) return;
      setState(() {
        _photos = photos;
        _urls
          ..clear()
          ..addAll(urls);
        _loading = false;
      });
    } catch (e) {
      logError('photo_slots_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل صورك، جرّب تاني';
        });
      }
    }
  }

  Future<void> _pick() async {
    List<XFile> picked;
    try {
      picked = await _picker.pickMultiImage(maxWidth: 1920, imageQuality: 85);
    } catch (e) {
      logError('photo_slots_screen._pick', e);
      showAppToast(context, 'مش قادرين نفتح الصور');
      return;
    }
    if (picked.isEmpty || !mounted) return;
    setState(() {
      _local.addAll(picked.take(_max - _count));
      _busy = true;
    });
    await _upload();
  }

  Future<void> _upload() async {
    try {
      final id = await _ensureDraft();
      for (final file in List<XFile>.from(_local)) {
        await _uploadPhoto(id, await file.readAsBytes());
        if (mounted) setState(() => _local.remove(file));
      }
      setState(() => _offline = false);
    } catch (e) {
      logError('photo_slots_screen._upload', e);
      if (mounted) setState(() => _error = 'مش قادرين نرفع الصورة، جرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
      await _load();
    }
  }

  Future<String> _ensureDraft() async {
    final existing = _requestId;
    if (existing != null) return existing;
    final id = await ref.read(requestRepositoryProvider).createDraft();
    _requestId = id;
    return id;
  }

  Future<void> _uploadPhoto(String requestId, List<int> bytes) async {
    await ref.read(requestRepositoryProvider).addPhoto(
          requestId: requestId,
          slotKey: null,
          bytes: bytes,
          kind: 'reference',
          sort: _photos.length + _local.length,
        );
  }

  Future<void> _remove(RequestPhoto photo) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'تحذف الصورة؟',
      message: 'الصورة وملاحظتها هيتشالوا من الطلب.',
      confirmLabel: 'احذف',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(photo);
      await _load();
    } catch (e) {
      logError('photo_slots_screen._remove', e);
      if (mounted) setState(() => _error = 'مش قادرين نحذف الصورة، جرّب تاني');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhotos = _count > 0;
    return AppFlowScaffold(
      title: 'صورك',
      steps: OrderSteps.single, step: 1,
      onBack: () => context.pop(),
      busy: _busy,
      banner: _offline
          ? const AppBanner(
              message: 'مش متصل — الصور هتترفع لما النت يرجع',
              tone: AppBannerTone.warning,
              iconPaths: OmranIcons.alert,
            )
          : _error == null
              ? null
              : AppBanner(
                  message: _error!,
                  tone: AppBannerTone.danger,
                  iconPaths: OmranIcons.alert,
                  actionLabel: 'جرّب تاني',
                  onAction: () {
                    setState(() => _error = null);
                    _upload();
                  },
                ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppHero(
                  title: 'ارفع صور التصميم من جهازك',
                  message: 'لحد ٨ صور. ارفع اللي عاجبك، وارجع زوّد صور بعدين لو افتكرت حاجة — الطلب مش بيقفل.',
                ),
                const SizedBox(height: AppSpace.x4),
                if (!_full)
                  AppDropZone(
                    label: 'اختار صور من جهازك',
                    hint: 'JPG أو PNG · لحد ٨ صور',
                    onTap: _pick,
                  ),
                if (hasPhotos) ...[
                  const SizedBox(height: AppSpace.x4),
                  AppSectionLabel(
                    'الصور اللي رفعتها',
                    trailing: AppCounterChip(current: _count, max: _max),
                  ),
                  const SizedBox(height: AppSpace.x2),
                  AppThumbStrip(
                    children: [
                      for (var i = 0; i < _photos.length; i++)
                        AppThumb(
                          number: i + 1,
                          imageUrl: _urls[_photos[i].id],
                          onTap: () => context.push('/request/$_requestId/photo-notes', extra: i),
                          onLongPress: () => _remove(_photos[i]),
                        ),
                      for (var i = 0; i < _local.length; i++)
                        AppThumb(
                          number: _photos.length + i + 1,
                          file: File(_local[i].path),
                          uploading: true,
                        ),
                      if (!_full) AppAddThumb(onTap: _pick),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x4),
                  const AppBanner(
                    message: 'كل صورة بتاخد رقمها لوحدها. الأرقام دي هي اللي هتستخدمها في الملاحظات.',
                    tone: AppBannerTone.warning,
                    iconPaths: OmranIcons.image,
                  ),
                ],
                const SizedBox(height: AppSpace.x4),
                const AppBanner(
                  message: 'صورك بتتحفظ في طلبك، ومش بتتشال من جهازك.',
                  tone: AppBannerTone.info,
                  iconPaths: OmranIcons.lock,
                ),
              ],
            ),
      primary: AppButton(
        label: 'كمّل للملاحظات',
        onPressed: hasPhotos && !_busy && !_offline
            ? () => context.push('/request/${_requestId ?? 'new'}/photo-notes')
            : null,
      ),
      secondary: AppButtonSecondary(
        label: 'مش لاقي تصميم؟ اختار من معرض عمران',
        onPressed: () => context.push('/gallery'),
      ),
    );
  }
}
