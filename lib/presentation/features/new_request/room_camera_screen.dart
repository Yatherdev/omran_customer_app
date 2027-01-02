// صور الأوضة والمكان — الخطوة التانية في الرحلة.
//
// الصفحة دي بتجمع حاجتين كانوا شاشتين: صور التصميم، وصورة المكان مع سؤال
// جاهزية المكان. التصميم المعتمد بيرسمهم صفحة واحدة، والعميل بيصوّر
// الاتنين في نفس الوقت.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_confirm_dialog.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'journey_steps.dart';
import 'room_question_tiles.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';
import 'room_localization.dart';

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

/// جاهزية المكان: نفس أكواد الداتابيز، ونفس الترتيب اللي في التصميم.
enum _PlaceReadiness {
  ready('ready'),
  finishing('finishing'),
  underConstruction('under_construction'),
  designOnly('design_only');

  const _PlaceReadiness(this.value);

  final String value;

  String label(AppLocalizations l10n) => switch (this) {
    _PlaceReadiness.ready => l10n.placeReady,
    _PlaceReadiness.finishing => l10n.placeFinishing,
    _PlaceReadiness.underConstruction => l10n.placeUnderConstruction,
    _PlaceReadiness.designOnly => l10n.placeDesignOnly,
  };
}

class _RoomCameraScreenState extends ConsumerState<RoomCameraScreen> {
  static const int _maxPhotos = 8;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _local = <XFile>[];
  final Map<String, String> _urls = <String, String>{};

  bool _loading = true;
  bool _busy = false;
  bool _placeBusy = false;
  String? _error;

  /// نفس الاسم جوه جملة: «Photo of the kitchen» مش «Photo of Kitchen».
  String _roomInSentence(AppLocalizations l10n) => localizedRoomInSentence(
        l10n,
        roomKey: _room.roomKey,
        nameAr: _roomName,
        isArabic: l10n.localeName != 'en',
      );

  /// رسالة جاهزة للعرض من غير context — بتتحوّل للغة وقت الرسم.
  _CameraMsg? _msg;

  String? _messageFor(AppLocalizations l10n) {
    if (_error != null) return _error;
    return switch (_msg) {
      null => null,
      _CameraMsg.roomMissing => l10n.roomNotFoundRestart,
      _CameraMsg.loadPhotosFailed => l10n.weCouldnTLoadPhotos,
      _CameraMsg.cameraPermission => l10n.cameraPermissionNeeded,
      _CameraMsg.cameraFailed => l10n.weCouldnTOpenCamera,
      _CameraMsg.needOnePhoto => l10n.uploadAtLeastOnePhoto,
      _CameraMsg.savePhotoFailed => l10n.weCouldnTSavePhoto,
      _CameraMsg.savePlacePhotoFailed => l10n.savePlacePhotoError,
    };
  }

  // الصور والأوضة من الكنترولر — الشاشة مابتمسكش بيانات طلب.
  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId ?? 'new'));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId ?? 'new').notifier);
  List<RequestPhoto> get _photos => _journey.photosOf(widget.index);
  RoomDraft get _room => _journey.room(widget.index);

  /// صورة المكان: صورة واحدة، مربوطة بالأوضة.
  RequestPhoto? get _placePhoto {
    final id = _room.placePhotoId;
    if (id == null) return null;
    for (final p in _journey.photos) {
      if (p.id == id) return p;
    }
    return null;
  }

  String? get _placeReady => _room.placeReady.isEmpty ? null : _room.placeReady;

  /// عدّاد الرفع: «بنرفع ٣ من ٨» — الرفع بيفضل متسلسل (الترتيب
  /// والأخطاء)، والمؤشر بيوري العميل إن الشغل ماشي.
  int _uploadTotal = 0;
  int _uploaded = 0;

  /// رقم الطلب: بيبدأ null في أول شاشة من وضع الأوضة الواحدة،
  /// وأول رفع بيخلقه ويكتبه هنا.
  String? _requestId;

  String get _roomName => _room.nameAr;

  @override
  void initState() {
    super.initState();
    // بيانات الرحلة في الكنترولر خلاص: الشاشة بتفتح مليانة على طول،
    // ومفيش فريم فاضي قبل ما القراءة ترجع.
    _loading = !ref.read(journeyControllerProvider(widget.requestId ?? 'new')).loaded;
    // روابط الصور اللي اتجهّزت قبل الانتقال: بتتفتح مليانة.
    _urls.addAll(_ctl.photoUrls);
    _requestId = widget.requestId;
    _read();
  }

  Future<void> _read() async {
    if (_requestId == null) {
      // مفيش طلب: مفيش أوضة. الترتيب بقى أوضة الأول وبعدها صور.
      setState(() {
        _loading = false;
        _msg = _CameraMsg.roomMissing;
      });
      return;
    }
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded) {
      setState(() {
        _loading = false;
        _error = state.readFailed
            ? state.errorFor(
                isArabic: AppLocalizations.of(context).localeName != 'en',
              )
            : null;
        _msg = state.readFailed ? null : _CameraMsg.loadPhotosFailed;
      });
      return;
    }
    if (widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = state.readFailed
            ? state.errorFor(
                isArabic: AppLocalizations.of(context).localeName != 'en',
              )
            : null;
        _msg = state.readFailed ? null : _CameraMsg.roomMissing;
      });
      return;
    }
    setState(() {
      _loading = false;
      _error = null;
      _msg = null;
    });
    await _loadUrls();
  }

  /// التوقيع بالتوازي ومعزول لكل صورة: صورة واحدة تفشل مابتوقفش
  /// الباقي، ومفيش setState لكل صورة.
  Future<void> _loadUrls() async {
    final catalog = ref.read(catalogRepositoryProvider);
    // snapshot من اللي محتاج توقيع، قبل أي await
    final pending = <RequestPhoto>[
      for (final p in <RequestPhoto>[..._photos, if (_placePhoto != null) _placePhoto!])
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
    try {
      final files = await _picker.pickMultiImage(
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (files.isEmpty) return;
      if (!mounted) return;
      setState(() => _local.addAll(files.take(left)));
    } on PlatformException catch (e) {
      if (!mounted) return;
      // إذن الكاميرا/الصور مرفوض: العميل لازم يعرف إنه هو اللي يفتح
      // الإعدادات، مش إن التطبيق «مش شغال».
      final denied = e.code.contains('access_denied') ||
          e.code.contains('permission');
      setState(() {
        _error = null;
        _msg = denied ? _CameraMsg.cameraPermission : _CameraMsg.cameraFailed;
      });
    } catch (e) {
      logError('room_camera_screen._pick', e);
      if (mounted) {
        setState(() {
          _error = null;
          _msg = _CameraMsg.cameraFailed;
        });
      }
    }
  }

  /// صورة المكان: واحدة بس، وبتتكتب على الأوضة على طول.
  Future<void> _pickPlace(ImageSource source) async {
    final requestId = _requestId;
    if (requestId == null) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (file == null) return;
      setState(() {
        _placeBusy = true;
        _msg = null;
        _error = null;
      });
      final repo = ref.read(requestRepositoryProvider);
      final photo = await repo.addPhoto(
        requestId: requestId,
        bytes: await file.readAsBytes(),
        kind: 'place',
        roomIndex: widget.index,
      );
      // الصورة بتتحط في الحالة على طول، والحفظ في الخلفية — مفيش قراءة تانية.
      _ctl.addPhoto(photo);
      _ctl.setPlacePhoto(widget.index, photo.id);
      unawaited(_ctl.flush());
      if (!mounted) return;
      setState(() => _placeBusy = false);
      await _loadUrls();
    } catch (e) {
      logError('room_camera_screen._pickPlace', e);
      if (mounted) {
        setState(() {
          _placeBusy = false;
          _msg = _CameraMsg.savePlacePhotoFailed;
        });
      }
    }
  }

  /// جاهزية المكان: بتتكتب على الأوضة في الكنترولر، وهو اللي بيحفظ.
  void _setReady(String value) {
    _ctl.setPlaceReady(widget.index, value);
    unawaited(_ctl.flush());
  }

  /// بيرفع الصور اللي لسه على الجهاز، ويرجّع أرقامها في الداتابيز.
  /// متسلسل عن قصد: ترتيب الصور هو ترتيب عرضها، وفشل صورة واحدة
  /// بيوقف الباقي بخطأ واضح.
  Future<List<String>> _uploadPending() async {
    final repo = ref.read(requestRepositoryProvider);
    final requestId = _requestId;
    if (requestId == null) {
      // مفيش طلب = مفيش أوضة. الترتيب بقى: اختيار الأوضة الأول، وبعدها الصور.
      throw StateError('room_missing');
    }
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
      final photo = await repo.addPhoto(
        requestId: requestId,
        bytes: await file.readAsBytes(),
        roomIndex: widget.index,
      );
      // الصورة بتتحط في الحالة على طول: مفيش قراءة من السيرفر بعد الرفع.
      _ctl.addPhoto(photo);
      ids.add(photo.id);
      if (mounted) {
        setState(() {
          _uploaded++;
          _local.remove(file);
        });
      }
    }
    return ids;
  }

  /// بيكتب أرقام الصور الجديدة جوه الأوضة، عشان الأوضة تعرف صورها.
  /// في أول شاشة من وضع الأوضة الواحدة مفيش أوضة لسه — بتتخطى بهدوء.
  Future<void> _savePhotoIds(List<String> newIds) async {
    if (newIds.isEmpty) return;
    // الصور بتتربط بالأوضة في الكنترولر، وهو اللي بيحفظ.
    _ctl.addPhotoIds(widget.index, newIds);
    // الحفظ في الخلفية: مفيش قراءة تانية بعد الرفع.
    unawaited(_ctl.flush());
  }

  Future<void> _next() async {
    // صورة الأوضة إجبارية: مفيش أوضة بتكمّل من غير صورة واحدة على الأقل.
    if (_photos.isEmpty && _local.isEmpty) {
      setState(() {
        _error = null;
        _msg = _CameraMsg.needOnePhoto;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      final ids = await _uploadPending();
      if (!mounted) return;
      await _savePhotoIds(ids);
      if (!mounted) return;
      // بعد الصور والمكان: «ملاحظات الصور»، خطوة لكل أوضة. الشاشة الجاية
      // بتتجهّز (روابط صورها) والشريط شغال، وبعدها بننتقل.
      await _ctl.prepareStep(() => _ctl.warmPhotos(_photos));
      if (!mounted) return;
      pushOnce(context, '/request/${widget.requestId}/room/${widget.index}/photo-notes');
    } catch (e) {
      logError('room_camera_screen._next', e);
      if (mounted) {
        setState(() {
          _error = null;
          _msg = _CameraMsg.savePhotoFailed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(RequestPhoto photo) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showAppConfirmDialog(
      context,
      title: l10n.deleteThisPhoto,
      message: l10n.photoWillBeRemoved,
      confirmLabel: l10n.delete,
    );
    if (ok != true) return;
    await ref.read(requestRepositoryProvider).deletePhoto(photo);
    // الكنترولر بيشيلها من الأوضة ومن حالته، وبعدها بيحفظ.
    _ctl.removePhotoId(widget.index, photo.id);
    await _ctl.flush();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = AppFormats.of(l10n.localeName);
    // اشتراك في الكنترولر: أي تغيير في الطلب بيرسم الشاشة تاني.
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId ?? 'new').select((s) => (s.loaded, s.rooms, s.photos)));

    final placePhoto = _placePhoto;

    // مفيش «صفحة خطأ» في الشاشة دي: أي فشل قراءة بيظهر في البانر
    // فوق المحتوى، ومحتوى الرفع بيفضل معروض دايماً.
    return AppFlowBody(
      contentMaxWidth: kJourneyContentMaxWidth,
      footerInset: kJourneyFooterInset,
      busy: _busy || _placeBusy,
      banner: _messageFor(l10n) == null
          ? null
          : OmranBanner(
              message: _messageFor(l10n)!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: l10n.retry,
              onAction: () {
                setState(() {
                  _error = null;
                  _msg = null;
                });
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
                          ? l10n.designPhotos
                          : l10n.photosAndPlaceTitle(_roomInSentence(l10n)),
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppSectionLabel(
                      l10n.designPhotos,
                      trailing: Text(
                        l10n.upToEightPhotos,
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.ink3),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppDropZone(
                      label: l10n.uploadRoomPhotosFrom,
                      hint: l10n.jPGOrPNGUp,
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
                          l10n.uploadingCount(f.digits(_uploaded), f.digits(_uploadTotal)),
                          style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                              .copyWith(color: AppColors.ink2),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x3),
                    OmranBanner(
                      message: l10n.photosStayPhoneWe,
                      tone: OmranBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppSectionLabel(
                      l10n.placePhotoTitle,
                      trailing: Text(
                        l10n.onePhotoBadge,
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.ink3),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppDropZone(
                      label: l10n.takePlacePhoto,
                      hint: placePhoto != null
                          ? l10n.placePhotoSaved
                          : l10n.placePhotoFormats,
                      iconPaths: OmranIcons.camera,
                      onTap: _placeBusy ? null : () => _pickPlace(ImageSource.camera),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppDropZone(
                      label: l10n.chooseFromGallery,
                      hint: '',
                      iconPaths: OmranIcons.image,
                      onTap: _placeBusy ? null : () => _pickPlace(ImageSource.gallery),
                    ),
                    if (placePhoto != null) ...<Widget>[
                      const SizedBox(height: AppSpace.x3),
                      AppThumbStrip(
                        children: <Widget>[
                          AppThumb(
                            number: 1,
                            imageUrl: _urls[placePhoto.id],
                            onTap: () => _remove(placePhoto),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.x4),
                    // صفحة الصور مش كارت واحد: كل بلوك فيها نوعه مختلف —
                    // منطقة رفع، صورة، وبعدها اختيار. المالك طلب إنها تفضل
                    // بلوكات منفصلة زي ما هي.
                    AppSectionLabel(l10n.placeReadyQuestion),
                    const SizedBox(height: AppSpace.x2),
                    for (final opt in _PlaceReadiness.values) ...<Widget>[
                      if (opt != _PlaceReadiness.values.first)
                        const SizedBox(height: kJourneyRowGap),
                      AnswerRow(
                        label: opt.label(l10n),
                        picked: _placeReady == opt.value,
                        height: kJourneyRowHeight,
                        multi: false,
                        onTap: () => _setReady(opt.value),
                      ),
                    ],
                    const SizedBox(height: AppSpace.x3),
                    OmranBanner(
                      message: l10n.placePhotoOptional,
                      tone: OmranBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: _roomName.isEmpty
            ? l10n.continueButton
            : l10n.continueToRoomPhotoNotes,
        onPressed: _loading || _busy ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: l10n.back,
        onPressed: () => goBack(context),
      ),
    );
  }
}

/// رسالة جاهزة للعرض بتتحوّل للغة وقت الرسم، عشان الشاشة تقدر تقرأ من
/// initState من غير context.
enum _CameraMsg {
  roomMissing,
  loadPhotosFailed,
  cameraPermission,
  cameraFailed,
  needOnePhoto,
  savePhotoFailed,
  savePlacePhotoFailed,
}
