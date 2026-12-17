// صور الأوضة (الكاميرا)
// أول خطوة في كل أوضة. الصور بتتربط بالأوضة دي بس عن طريق room_index.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_confirm_dialog.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'full_furnishing_journey.dart';
import '../../../core/error_log.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';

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

  /// عدّاد الرفع: «بنرفع ٣ من ٨» — الرفع بيفضل متسلسل (الترتيب
  /// والأخطاء)، والمؤشر بيوري العميل إن الشغل ماشي.
  int _uploadTotal = 0;
  int _uploaded = 0;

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
    Map<String, dynamic>? request;
    try {
      request = await ref.read(roomRequestProvider(id).future);
    } catch (e) {
      logError('room_camera_screen._read.request', e);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = failureFrom(e, operation: 'room_camera_screen._read').message;
      });
      return;
    }
    if (!mounted) return;
    // مزامنة الذاكرة مع الطلب: رقم الطلب بيتحفظ عشان
    // room_picker ميعملش مسودة جديدة بعد إعادة تشغيل التطبيق.
    if (request != null) {
      ref.read(fullFurnishingProvider.notifier).state =
          FullFurnishingState(
        requestId: id,
        picked: ref.read(fullFurnishingProvider).picked,
      );
    }
    // الحالة دي مسموحة قبل اختيار الأوضة بس. rooms.isEmpty لوحدها
    // هي الدليل: المسودة بتتعمل قبل الاختيار وبصور أول رفع.
    final beforeSelection = roomsOf(request).isEmpty;
    if (beforeSelection) {
      List<RequestPhoto> photos;
      try {
        photos = await ref
            .read(requestRepositoryProvider)
            .fetchPhotos(id);
      } catch (e) {
        logError('room_camera_screen._read.fetchPhotos', e);
        if (!mounted) return;
        // فشل حقيقي: الخطأ يظهر جوه الشاشة، والصور اللي على الجهاز
        // بتفضل مكانها.
        setState(() {
          _load = null;
          _loading = false;
          _error = 'مش قادرين نحمّل صورك، جرّب تاني';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _load = null; // مفيش أوضة ومفيش اسم أوضة — ومفيش خطأ
        _photos = <RequestPhoto>[
          for (final p in photos)
            if (p.roomIndex == widget.index) p,
        ];
        _loading = false;
        _error = null; // بس بعد قراءة ناجحة فعلاً
      });
      await _loadUrls();
      return;
    }
    final load = roomLoadFromRequest(request, id, widget.index);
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

  /// التوقيع بالتوازي ومعزول لكل صورة: صورة واحدة تفشل مابتوقفش
  /// الباقي، ومفيش setState لكل صورة.
  Future<void> _loadUrls() async {
    final catalog = ref.read(catalogRepositoryProvider);
    // snapshot من اللي محتاج توقيع، قبل أي await
    final pending = <RequestPhoto>[
      for (final p in _photos)
        if (!_urls.containsKey(p.id)) p,
    ];
    if (pending.isEmpty) return;
    final results = await Future.wait(pending.map((p) async {
      try {
        final url = await catalog.signedUrl('request-media', p.storagePath);
        return MapEntry(p.id, url);
      } catch (e) {
        logError('room_camera_screen._loadUrls', e);
        return null; // صورة واحدة تفشل ما توقفش الباقي
      }
    }));
    if (!mounted) return;
    setState(() {
      for (final r in results) {
        if (r != null) _urls[r.key] = r.value;
      }
    });
  }

  Future<void> _pick() async {
    final left = _maxPhotos - _photos.length - _local.length;
    if (left <= 0) return;
    final files = await _picker.pickMultiImage(
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (files.isEmpty) return;
    if (!mounted) return;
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
    );
    return id;
  }

  /// بيرفع الصور اللي لسه على الجهاز، ويرجّع أرقامها في الداتابيز.
  /// متسلسل عن قصد: ترتيب الصور هو ترتيب عرضها، وفشل صورة واحدة
  /// بيوقف الباقي بخطأ واضح.
  Future<List<String>> _uploadPending() async {
    final repo = ref.read(requestRepositoryProvider);
    final requestId = await _ensureDraft();
    final pending = List<XFile>.from(_local);
    if (pending.isEmpty) return const <String>[];
    if (mounted) {
      setState(() {
        _uploadTotal = pending.length;
        _uploaded = 0;
      });
    }
    final ids = <String>[];
    for (final file in pending) {
      final id = await repo.addPhoto(
        requestId: requestId,
        bytes: await file.readAsBytes(),
        roomIndex: widget.index,
      );
      ids.add(id);
      if (mounted) {
        setState(() {
          _uploaded++;
          _local.remove(file);
        });
      }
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
    Map<String, dynamic>? request;
    try {
      request = await ref.read(roomRequestProvider(id).future);
    } catch (e) {
      logError('room_camera_screen._goNext', e);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            failureFrom(e, operation: 'room_camera_screen._goNext').message;
      });
      return;
    }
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
      // بعد الاختيار: فيه أوضة → بنقرا الطلب ونكتب أرقام الصور عليها.
      // قبل الاختيار (وضع القطعة الواحدة ولسه مفيش أوض): مفيش أوضة
      // تتكتب عليها — الصور في request_photos بـ room_index = 0
      // بتتربط بالقطعة عند الاختيار.
      final request = await ref.read(roomRequestProvider(id).future);
      if (!mounted) return;
      if (roomsOf(request).isNotEmpty) {
        final load = roomLoadFromRequest(request, id, widget.index);
        if (load.ok) {
          _load = load;
          await _savePhotoIds(ids);
        }
      }
      // بعد الصور بتيجي «ملاحظات الصور»، خطوة لكل أوضة في الوضعين
      // (أوضة واحدة أو فرش كامل). المسار بالـindex، مش مسار مفرد
      // بيفتح أوضة ٠ ويسيب باقي الأوض من غير ملاحظات صور.
      // «أخرى» زي أي قسم: نفس المسار، مفيش استثناء.
      await _goNext('/request/$id/room/${widget.index}/photo-notes');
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
    // مفيش «صفحة خطأ» في الشاشة دي: أي فشل قراءة بيظهر في البانر
    // فوق المحتوى، ومحتوى الرفع بيفضل معروض دايماً.
    return AppFlowBody(
      busy: _busy,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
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
                    if (_uploadTotal > _uploaded)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.x2),
                        child: Text(
                          'بنرفع ${arDigits(_uploaded)} من ${arDigits(_uploadTotal)}',
                          style: AppType.of(context).caption
                              .copyWith(color: AppColors.ink2),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x3),
                    const AppBanner(
                      message: 'صورك مش بتتشال من عندك. بنستخدمها في الطلب بس.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: _roomName.isEmpty ? 'كمّل' : 'كمّل لملاحظات صور $_roomName',
        onPressed: _loading || _busy ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}
