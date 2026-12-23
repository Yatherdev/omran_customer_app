// SCREEN: مكان الأوضة (خطوة ٢)
// صورة واحدة للمكان بتتربط بالأوضة دي بس عن طريق room_index.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/request_repository.dart';
import '../../../core/nav_guard.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'journey_controller.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

class RoomPlaceScreen extends ConsumerStatefulWidget {
  const RoomPlaceScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  /// null يعني مفيش طلب لسه — الصور مرفوضة لحد ما المسودة تتعمل.
  final String? requestId;

  /// مكان الأوضة في ترتيب العميل، من الصفر.
  final int index;

  @override
  ConsumerState<RoomPlaceScreen> createState() => _RoomPlaceScreenState();
}

class _RoomPlaceScreenState extends ConsumerState<RoomPlaceScreen> {
  final ImagePicker _picker = ImagePicker();
  final Map<String, String> _urls = <String, String>{};

  bool _loading = true;
  bool _busy = false;
  String? _error;

  // المكان والصورة من الكنترولر — الشاشة مابتمسكش بيانات طلب.
  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId ?? 'new'));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId ?? 'new').notifier);
  RoomDraft get _room => _journey.room(widget.index);
  bool get _hasPhoto => _room.placePhotoId != null;

  /// رقم الطلب — null قبل إنشاء المسودة.
  String? _requestId;

  /// جاهزية مكان الأوضة دي: ready | finishing | under_construction |
  /// design_only. بتتكتب على الأوضة نفسها، مش على الطلب.
  String? get _ready => _room.placeReady.isEmpty ? null : _room.placeReady;

  /// الاختيارات الأربعة اللي في البريف، بنفس صيغة التصميم (كارت لكل اختيار).
  static const _readyOptions = <(String, String)>[
    ('المكان جاهز للقياس', 'ready'),
    ('لسه بيتشطب', 'finishing'),
    ('تحت الإنشاء', 'under_construction'),
    ('تصميم بس', 'design_only'),
  ];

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
      setState(() {
        _loading = false;
        _error = 'الطلب مش موجود، ابدأ من اختيار الأوضة';
      });
      return;
    }
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded || widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = state.readFailed
            ? state.error!
            : 'الأوضة مش موجودة، ابدأ من اختيار الأوضة';
      });
      return;
    }
    setState(() {
      _loading = false;
      _error = null;
    });
    final photoId = _room.placePhotoId;
    if (photoId == null) return;
    final catalog = ref.read(catalogRepositoryProvider);
    for (final p in _journey.photos) {
      if (p.id != photoId || _urls.containsKey(p.id)) continue;
      final url = await catalog.signedUrl('request-media', p.storagePath);
      if (!mounted) return;
      setState(() => _urls[p.id] = url);
    }
  }

  Future<void> _setReady(String value) async {
    // الجاهزية على الأوضة في الكنترولر، وهو اللي بيحفظ.
    _ctl.setPlaceReady(widget.index, value);
    setState(() => _error = null);
    await _ctl.flush();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (file == null) return;
      final requestId = _requestId;
      if (requestId == null) return;
      setState(() => _busy = true);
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
      setState(() => _busy = false);
    } catch (e) {
      logError('room_place_screen._pick', e);
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'مش قادرين نحفظ الصورة، جرّب تاني.';
        });
      }
    }
  }

  /// الترتيب بقى: أوضة الأول، وبعدها صور. فالأوضة موجودة دايمًا هنا.
  Future<void> _goNext() async {
    if (_requestId == null) {
      replaceOnce(context, '/request/new/rooms');
      return;
    }
    if (_journey.rooms.isEmpty || widget.index >= _journey.rooms.length) {
      setState(() => _error = 'الأوضة مش موجودة، ابدأ من اختيار الأوضة');
      return;
    }
    // الحفظ في الخلفية والانتقال فوري — البيانات في الكنترولر.
    unawaited(_ctl.flush());
    pushOnce(context, '/request/$_requestId/room/${widget.index}/questions');
  }

  void _next() => _goNext();

  @override
  Widget build(BuildContext context) {
    // اشتراك في الكنترولر: أي تغيير في الطلب بيرسم الشاشة تاني.
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId ?? 'new').select((s) => (s.loaded, s.rooms, s.photos)));

    // أي فشل قراءة بيظهر في البانر فوق المحتوى — مفيش صفحة خطأ
    // بتستبدل الخطوة، ومحتوى الاختيار بيفضل معروض.
    return AppFlowBody(
      busy: _busy,
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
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
                    const SizedBox(height: AppSpace.x4),
                    const AppSectionLabel('المكان جاهز إمتى؟'),
                    const SizedBox(height: AppSpace.x2),
                    for (final opt in _readyOptions)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpace.blockGap),
                        child: AppLevelCard(
                          title: opt.$1,
                          caption: '',
                          selected: _ready == opt.$2,
                          onTap: () => _setReady(opt.$2),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x3),
                    const OmranBanner(
                      message: 'مش هتقدر تصوّر دلوقتي؟ كمّل — الصورة اختيارية.',
                      tone: OmranBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: 'كمّل للأسئلة',
        onPressed: _loading || _busy ? null : _next,
      ),
    );
  }
}
