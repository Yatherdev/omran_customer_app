import 'package:flutter/material.dart';
import '../../../../core/count_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/error_log.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/formatters.dart';
import '../../../../core/theme/theme.dart';
import '../../../../data/catalog_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/request_repository.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_photo_viewer.dart';
import '../../../../widgets/omran_dialogs.dart';

/// أقصى عدد صور للمكان في الشيت — أكتر من كده بيلخبط الشكل ومش بيزوّد دقة.
const int _maxPhotos = 4;

/// «صور المكان» — صور اختيارية يرفعها العميل للمكان اللي هنشتغل فيه.
///
/// بتترفع على طول لما يختارها (مش مع الحفظ)، عشان لو قفل الشيت الصور تفضل
/// موجودة. الموظف بيشوفها في شاشة الطلب في قسم لوحده.
class SpacePhotosBlock extends ConsumerStatefulWidget {
  const SpacePhotosBlock({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<SpacePhotosBlock> createState() => _SpacePhotosBlockState();
}

class _SpacePhotosBlockState extends ConsumerState<SpacePhotosBlock> {
  final ImagePicker _picker = ImagePicker();
  final Map<String, String> _urls = <String, String>{};
  List<RequestPhoto> _photos = const <RequestPhoto>[];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final all =
          await ref.read(requestRepositoryProvider).fetchPhotos(widget.requestId);
      final place = <RequestPhoto>[
        for (final p in all)
          if (p.kind == 'place') p,
      ];
      final signed = await ref
          .read(catalogRepositoryProvider)
          .signedUrls('request-media', <String>[
        for (final p in place) p.storagePath,
      ]);
      if (!mounted) return;
      setState(() {
        _photos = place;
        _urls.addAll(signed);
      });
    } catch (e) {
      logError('space_photos._load', e);
    }
  }

  List<String> get _openUrls => <String>[
        for (final p in _photos)
          if ((_urls[p.storagePath] ?? '').isNotEmpty) _urls[p.storagePath]!,
      ];

  Future<void> _add() async {
    if (_busy) return;
    final remaining = _maxPhotos - _photos.length;
    if (remaining <= 0) {
      showOmranToast(
          context,
          AppLocalizations.of(context).countSpacePhotoLimit(
              _maxPhotos,
              AppFormats.of(AppLocalizations.of(context).localeName)));
      return;
    }
    setState(() => _busy = true);
    try {
      final picked = (await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 2000,
      ))
          .take(remaining)
          .toList();
      if (picked.isEmpty || !mounted) return;

      final single = picked.length == 1;
      final ok = await showOmranConfirm(
        context,
        title: single
            ? AppLocalizations.of(context).addPlacePhoto
            : AppLocalizations.of(context).countAddPhotos(
                picked.length,
                AppFormats.of(AppLocalizations.of(context).localeName)),
        message: AppLocalizations.of(context).spacePhotosWhy,
        confirmLabel: AppLocalizations.of(context).addPhotoAction,
        icon: Icons.add_photo_alternate_outlined,
      );
      if (!ok || !mounted) return;

      final repo = ref.read(requestRepositoryProvider);
      for (final x in picked) {
        final bytes = await x.readAsBytes();
        final ext = x.name.contains('.') ? x.name.split('.').last : 'jpg';
        await repo.addPhoto(
          requestId: widget.requestId,
          bytes: bytes,
          kind: 'place',
          folder: 'place',
          linkRoom: false,
          contentType: _mimeOf(ext),
          ext: ext,
        );
      }
      await _load();
    } catch (e) {
      logError('space_photos._add', e);
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).uploadPhotosFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(RequestPhoto photo) async {
    if (_busy) return;
    final ok = await showOmranConfirm(
      context,
      title: AppLocalizations.of(context).deletePhotoTitle,
      message: AppLocalizations.of(context).spacePhotoDeleteMessage,
      confirmLabel: AppLocalizations.of(context).deleteAction,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(photo);
      await _load();
    } catch (e) {
      logError('space_photos._remove', e);
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).deletePhotoFailedNow);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(int index) {
    final urls = _openUrls;
    if (urls.isEmpty) return;
    openPhotoViewer(context, urls: urls, initial: index.clamp(0, urls.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              AppLocalizations.of(context).placePhotos,
              style: text.caption.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              AppLocalizations.of(context).optional,
              style: text.caption.copyWith(color: AppColors.faint),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.inputBorder),
          ),
          padding: const EdgeInsets.all(AppSpace.s12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: [
                _AddTile(busy: _busy, onTap: _add),
                for (var i = 0; i < _photos.length; i++) ...[
                  const SizedBox(width: AppSpace.s8),
                  _PhotoTile(
                    url: _urls[_photos[i].storagePath] ?? '',
                    onTap: () => _open(i),
                    onRemove: () => _remove(_photos[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          AppLocalizations.of(context).spacePhotosHint,
          style: text.caption.copyWith(color: AppColors.faint),
        ),
      ],
    );
  }

  static String _mimeOf(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSize.spaceTileWidth,
      height: AppSize.spaceTileHeight,
      child: Material(
        color: AppColors.ctaSoft,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          onTap: busy ? null : onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.thumb),
              border: Border.all(color: AppColors.brass),
            ),
            alignment: Alignment.center,
            child: busy
                ? const SizedBox(
                    width: AppIconSize.lg,
                    height: AppIconSize.lg,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.brass),
                    ),
                  )
                : const Icon(Icons.add, size: AppIconSize.xxl, color: AppColors.brass),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.url,
    required this.onTap,
    required this.onRemove,
  });

  final String url;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSize.spaceTileWidth,
      height: AppSize.spaceTileHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: Material(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.thumb),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: url.isEmpty
                    ? const Center(
                        child: SizedBox(
                          width: AppIconSize.md,
                          height: AppIconSize.md,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : AppImage(url: url, memCacheWidth: 200),
              ),
            ),
          ),
          PositionedDirectional(
            top: AppSpace.s3,
            start: AppSpace.s3,
            child: Material(
              color: AppColors.heading.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const SizedBox(
                  width: AppSize.spaceBadge,
                  height: AppSize.spaceBadge,
                  child: Icon(Icons.close,
                      size: AppSize.spaceBadgeGlyph, color: AppColors.onPrimary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
