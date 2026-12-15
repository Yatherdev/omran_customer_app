// SCREEN 2: صور الأوضة (الكاميرا)
// أول خطوة في كل أوضة. الصور بتتربط بالأوضة دي بس عن طريق room_index.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_confirm_dialog.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../theme/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'full_furnishing_journey.dart';
import '../../../core/error_log.dart';

class RoomCameraScreen extends ConsumerStatefulWidget {
  const RoomCameraScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  /// null يعني مفيش طلب لسه — أول رفع بيعمل المسودة (وضع الأوضة الواحدة).
  final String? requestId;

  /// مكان الأوضة في ترتيب العميل، من الصفر.
  final int index;

  @override
  ConsumerState<RoomCameraScreen> createState() => _RoomCameraScreenState();
}

class _RoomCameraScreenState extends ConsumerState<RoomCameraScreen> {
  static const int _maxPhotos = 8;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _local = <XFile>[];
  final Map<String, String> _urls = <String, String>{};

  RoomLoad? _load;
  List<RequestPhoto> _photos = <RequestPhoto>[];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  /// رقم الطلب: بيبدأ null في أول شاشة من وضع الأوضة الواحدة،
  /// وأول رفع بيخلقه ويكتبه هنا.
  String? _requestId;

  String get _roomName => _load?.name ?? '';

  @override
  void initState() {
    super.initState();
    _requestId = widget.requestId;
    _read();
  }

  Future<void> _read() async {
    final id = _requestId;
    // مفيش طلب لسه: مفيش أوضة تتقري — الصور بس هي اللي على الشاشة.
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    final load = roomLoadFromRequest(
      await ref.read(roomRequestProvider(id).future),
      id,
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
    List<RequestPhoto> photos = <RequestPhoto>[];
    try {
      final all = await ref
          .read(requestRepositoryProvider)
          .fetchPhotos(id);
      photos = <RequestPhoto>[
        for (final p in all)
          if (p.roomIndex == widget.index) p,
      ];
    } catch (e) {
      logError('room_camera_screen._read', e);
      photos = <RequestPhoto>[];
    }
    if (!mounted) return;
    setState(() {
      _load = load;
      _photos = photos;
      _loading = false;
      _error = null;
    });
    await _loadUrls();
  }

  Future<void> _loadUrls() async {
    final catalog = ref.read(catalogRepositoryProvider);
    for (final photo in _photos) {
      if (_urls.containsKey(photo.id)) continue;
      final url = await catalog.signedUrl('request-media', photo.storagePath);
      if (!mounted) return;
      setState(() => _urls[photo.id] = url);
    }
  }

  Future<void> _pick() async {
    final left = _maxPhotos - _photos.length - _local.length;
    if (left <= 0) return;
    final files = await _picker.pickMultiImage(
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (files.isEmpty) return;
    setState(() => _local.addAll(files.take(left)));
  }

  /// المسودة بتتعمل مع أول رفع — نفس طريقة PhotoSlotsScreen.
  /// ورقمها بيتسجل في حالة الرحلة عشان شاشة اختيار الأوضة ترجعله.
  Future<String> _ensureDraft() async {
    final existing = _requestId;
    if (existing != null) return existing;
    final id = await ref.read(requestRepositoryProvider).createDraft();
    _requestId = id;
    ref.read(fullFurnishingProvider.notifier).state = FullFurnishingState(
      requestId: id,
      mode: ref.read(fullFurnishingProvider).mode,
    );
    return id;
  }

  /// بيرفع الصور اللي لسه على الجهاز، ويرجّع أرقامها في الداتابيز.
  Future<List<String>> _uploadPending() async {
    final repo = ref.read(requestRepositoryProvider);
    final requestId = await _ensureDraft();
    final ids = <String>[];
    for (final file in List<XFile>.from(_local)) {
      final id = await repo.addPhoto(
        requestId: requestId,
        bytes: await file.readAsBytes(),
        roomIndex: widget.index,
      );
      ids.add(id);
      if (mounted) setState(() => _local.remove(file));
    }
    return ids;
  }

  /// الدفع بيستنى الطلب يبقى مقروء — وهوا أصلاً متجهز من الشِل،
  /// فمفيش صفحة بتتفتح فاضية أو بسكيلتون.
  /// الـ provider بيرجّع null لو القراءة فشلت — ساعتها بنوقف بخطأ
  /// بدل ما نفتح الخطوة الجاية على طلب مش متأكدين منه.
  Future<void> _goNext(String path) async {
    final id = _requestId;
    if (id == null) return;
    setState(() => _busy = true);
    final request = await ref.read(roomRequestProvider(id).future);
    if (!mounted) return;
    if (request == null) {
      setState(() {
        _busy = false;
        _error = 'مش قادرين نفتح الخطوة الجاية، جرّب تاني';
      });
      return;
    }
    setState(() => _busy = false);
    context.replace(path);
  }

  /// بيكتب أرقام الصور الجديدة جوه الأوضة، عشان الأوضة تعرف صورها.
  /// في أول شاشة من وضع الأوضة الواحدة مفيش أوضة لسه — بتتخطى بهدوء.
  Future<void> _savePhotoIds(List<String> newIds) async {
    final load = _load;
    final requestId = _requestId;
    if (load == null || !load.ok || requestId == null || newIds.isEmpty) {
      return;
    }
    final room = Map<String, dynamic>.from(load.room);
    final ids = <String>[
      for (final v in (room['photo_ids'] as List?) ?? const <dynamic>[])
        if (v is String) v,
    ];
    room['photo_ids'] = <String>[...ids, ...newIds];
    await saveRoom(
      ref.read(requestRepositoryProvider),
      requestId,
      widget.index,
      room,
    );
    ref.invalidate(roomRequestProvider(requestId));
    if (!mounted) return;
    setState(() => _load = RoomLoad(
          requestId: load.requestId,
          rooms: <Map<String, dynamic>>[
            for (var i = 0; i < load.rooms.length; i++)
              i == load.index ? room : load.rooms[i],
          ],
          index: load.index,
        ));
  }

  Future<void> _next() async {
    // صورة الأوضة إجبارية: مفيش أوضة بتكمّل من غير صورة واحدة على الأقل.
    if (_photos.isEmpty && _local.isEmpty) {
      setState(() => _error = 'ارفع صورة واحدة على الأقل من الأوضة');
      return;
    }
    setState(() => _busy = true);
    try {
      final ids = await _uploadPending();
      final id = _requestId;
      if (!mounted || id == null) return;
      // وضع الأوضة الواحدة: أول شاشة مافيهاش طلب لسه، فـ _load فاضي.
      // بنقرا الطلب دلوقتي عشان photo_ids تتكتب على الأوضة الأولى.
      _load ??= roomLoadFromRequest(
        await ref.read(roomRequestProvider(id).future),
        id,
        widget.index,
      );
      await _savePhotoIds(ids);
      // وضع الأوضة الواحدة: بعد التصميم بتيجي ملاحظات الصور،
      // ووضع الفرش بيكمّل عادي على مكان الأوضة.
      final single = ref.read(fullFurnishingProvider).mode ==
          OrderJourneyMode.single;
      await _goNext(single
          ? '/request/$id/photo-notes'
          : '/request/$id/room/${widget.index}/place');
    } catch (e) {
      logError('room_camera_screen._next', e);
      if (mounted) setState(() => _error = 'الصورة ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(RequestPhoto photo) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'تحذف الصورة؟',
      message: 'الصورة هتتشال من الطلب.',
      confirmLabel: 'احذف',
    );
    if (ok != true) return;
    await ref.read(requestRepositoryProvider).deletePhoto(photo);
    final load = _load;
    final requestId = _requestId;
    if (load != null && load.ok && requestId != null) {
      final room = Map<String, dynamic>.from(load.room);
      room['photo_ids'] = <String>[
        for (final v in (room['photo_ids'] as List?) ?? const <dynamic>[])
          if (v is String && v != photo.id) v,
      ];
      await saveRoom(
        ref.read(requestRepositoryProvider),
        requestId,
        widget.index,
        room,
      );
      ref.invalidate(roomRequestProvider(requestId));
    }
    if (!mounted) return;
    setState(() => _photos = <RequestPhoto>[
          for (final p in _photos)
            if (p.id != photo.id) p,
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final load = _load;
    // مفيش طلب لسه (أول شاشة في وضع الأوضة الواحدة) مش حالة خطأ —
    // الشاشة بتعرض الرفع بس، من غير أوضة ومن غير اسم.
    final broken = !_loading &&
        _requestId != null &&
        (load == null || !load.ok);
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
          ? const AppSkeletonList(rows: 4)
          : broken
              ? AppErrorState(
                  title: load?.error ?? 'الأوضة مش موجودة في الطلب',
                  onRetry: _read,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppHero(
                      title: _roomName.isEmpty
                          ? 'صور التصميم'
                          : 'صورة $_roomName',
                      message:
                          'صورة واحدة كفاية نبدأ بيها. ولو عاجبك التفصيل في صورة والمقاس في صورة تانية، ارفعهم كلهم.',
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppDropZone(
                      label: 'ارفع صور الأوضة من جهازك',
                      hint: 'JPG أو PNG · لحد ٨ صور',
                      iconPaths: OmranIcons.upload,
                      onTap: _pick,
                    ),
                    if (_photos.isNotEmpty || _local.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpace.x3),
                      AppThumbStrip(
                        children: <Widget>[
                          for (var i = 0; i < _photos.length; i++)
                            AppThumb(
                              number: i + 1,
                              imageUrl: _urls[_photos[i].id],
                              onTap: () => _remove(_photos[i]),
                            ),
                          for (var i = 0; i < _local.length; i++)
                            AppThumb(
                              number: _photos.length + i + 1,
                              file: File(_local[i].path),
                            ),
                          if (_photos.length + _local.length < _maxPhotos)
                            AppAddThumb(onTap: _pick),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.x3),
                    const AppBanner(
                      message: 'صورك مش بتتشال من عندك. بنستخدمها في الطلب بس.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: broken
          ? null
          : AppButton(
              label: _roomName.isEmpty
                  ? 'كمّل'
                  : 'كمّل لمكان $_roomName',
              onPressed: _loading || _busy ? null : _next,
            ),
      secondary: AppButtonSecondary(
        label: broken ? 'رجوع للاختيار' : 'رجوع',
        onPressed: () {
          if (broken) {
            context.go('/full-furnishing');
          } else {
            goBack(context);
          }
        },
      ),
    );
  }
}
