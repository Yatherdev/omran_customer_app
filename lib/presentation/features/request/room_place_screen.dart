// SCREEN: مكان الأوضة (خطوة ٢)
// صورة واحدة للمكان بتتربط بالأوضة دي بس عن طريق room_index.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'full_furnishing_journey.dart';

class RoomPlaceScreen extends ConsumerStatefulWidget {
  const RoomPlaceScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;

  /// مكان الأوضة في ترتيب العميل، من الصفر.
  final int index;

  @override
  ConsumerState<RoomPlaceScreen> createState() => _RoomPlaceScreenState();
}

class _RoomPlaceScreenState extends ConsumerState<RoomPlaceScreen> {
  final ImagePicker _picker = ImagePicker();
  final Map<String, String> _urls = <String, String>{};

  RoomLoad? _load;
  bool _hasPhoto = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final load = roomLoadFromRequest(
      await ref.read(roomRequestProvider(widget.requestId).future),
      widget.requestId,
      widget.index,
    );
    if (!mounted) return;
    if (!load.ok) {
      setState(() {
        _load = load;
        _loading = false;
        _error = load.error;
      });
      return;
    }
    final photoId = load.room['place_photo_id'];
    setState(() {
      _load = load;
      _hasPhoto = photoId is String && photoId.isNotEmpty;
      _loading = false;
      _error = null;
    });
    final photos = await ref
        .read(requestRepositoryProvider)
        .fetchPhotos(widget.requestId);
    final mine = photos
        .where((p) => p.id == photoId || p.roomIndex == widget.index && p.kind == 'place')
        .toList();
    if (mine.isEmpty) return;
    final catalog = ref.read(catalogRepositoryProvider);
    for (final photo in mine) {
      if (_urls.containsKey(photo.id)) continue;
      final url = await catalog.signedUrl('request-media', photo.storagePath);
      if (!mounted) return;
      setState(() => _urls[photo.id] = url);
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() => _busy = true);
      final repo = ref.read(requestRepositoryProvider);
      final id = await repo.addPhoto(
        requestId: widget.requestId,
        bytes: await file.readAsBytes(),
        kind: 'place',
        roomIndex: widget.index,
      );
      final load = _load;
      if (load != null && load.ok) {
        final room = Map<String, dynamic>.from(load.room);
        room['place_photo_id'] = id;
        await saveRoom(repo, widget.requestId, widget.index, room);
        ref.invalidate(roomRequestProvider(widget.requestId));
      }
      if (!mounted) return;
      setState(() {
        _hasPhoto = true;
        _busy = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'الصورة ماحفظتش، جرّب تاني';
        });
      }
    }
  }

  /// الدفع بيستنى الطلب يبقى مقروء — وهوا أصلاً متجهز من الشِل.
  Future<void> _goNext() async {
    setState(() => _busy = true);
    await ref.read(roomRequestProvider(widget.requestId).future);
    if (!mounted) return;
    setState(() => _busy = false);
    context.push(
      '/request/${widget.requestId}/room/${widget.index}/questions',
    );
  }

  void _next() => _goNext();

  @override
  Widget build(BuildContext context) {
    final load = _load;
    final broken = !_loading && (load == null || !load.ok);
    return AppFlowBody(
      busy: _busy,
      banner: _error == null || broken
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
            ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
          : broken
              ? AppErrorState(
                  title: load?.error ?? 'الأوضة مش موجودة في الطلب',
                  onRetry: _read,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const AppHero(
                      title: 'صورة المكان',
                      message:
                          'صورة واحدة للمكان كفاية. الخبير بيعرف المساحة الحقيقية من غير ما يسافر.',
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppDropZone(
                      label: 'صوّر المكان',
                      hint: _hasPhoto ? 'تم — الصورة محفوظة' : 'JPG أو PNG · صورة واحدة',
                      iconPaths: OmranIcons.camera,
                      onTap: _busy ? null : () => _pick(ImageSource.camera),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppDropZone(
                      label: 'اختار من المعرض',
                      hint: '',
                      iconPaths: OmranIcons.image,
                      onTap: _busy ? null : () => _pick(ImageSource.gallery),
                    ),
                    if (_urls.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpace.x3),
                      AppThumbStrip(
                        children: <Widget>[
                          for (final entry in _urls.entries)
                            AppThumb(number: 1, imageUrl: entry.value),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.x3),
                    const AppBanner(
                      message: 'مش هتقدر تصوّر دلوقتي؟ كمّل — الصورة اختيارية.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: broken
          ? null
          : AppButton(
              label: 'كمل',
              onPressed: _loading || _busy ? null : _next,
            ),
      secondary: AppButtonSecondary(
        label: 'تخطي مؤقتاً',
        onPressed: _loading || _busy ? null : _goNext,
      ),
    );
  }
}
