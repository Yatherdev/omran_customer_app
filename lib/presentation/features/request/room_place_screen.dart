// SCREEN: مكان الأوضة (خطوة ٢)
// صورة واحدة للمكان بتتربط بالأوضة دي بس عن طريق room_index.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'full_furnishing_journey.dart';
import '../../../core/error_log.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';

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

  RoomLoad? _load;
  bool _hasPhoto = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  /// رقم الطلب — null قبل إنشاء المسودة.
  String? _requestId;

  /// جاهزية مكان الأوضة دي: ready | finishing | under_construction |
  /// design_only. بتتكتب على الأوضة نفسها (request_rooms)، مش على الطلب —
  /// فأوضة «لسه بيتشطب» مابتلغي «جاهز» بتاعة أوضة تانية في الفرش الكامل.
  String? _ready;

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
    _requestId = widget.requestId;
    _read();
  }

  Future<void> _read() async {
    final id = _requestId;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    Map<String, dynamic>? request;
    try {
      request = await ref.read(roomRequestProvider(id).future);
    } catch (e) {
      logError('room_place_screen._read.request', e);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = failureFrom(e, operation: 'room_place_screen._read').message;
      });
      return;
    }
    if (!mounted) return;
    // الجاهزية على الأوضة. لو الأوضة دي لسه مش متسجلة (مسودة المفرد قبل
    // اختيار الأوضة) بنقرا قيمة الطلب القديمة كاحتياطي.
    final savedRooms = roomsOf(request);
    final savedReady = widget.index < savedRooms.length
        ? savedRooms[widget.index]['place_ready']
        : request?['place_ready'];
    if (savedReady is String && placeReadyValues.contains(savedReady)) {
      _ready = savedReady;
    }
    // مزامنة الذاكرة مع الطلب: رقم الطلب بيتحفظ عشان
    // room_picker ميعملش مسودة جديدة بعد إعادة تشغيل التطبيق.
    if (request != null) {
      ref.read(fullFurnishingProvider.notifier).state =
          FullFurnishingState(
        requestId: id,
        picked: ref.read(fullFurnishingProvider).picked,
      );
    }
    // في وضع الأوضة الواحدة الصورة دي بتيجي قبل اختيار الأوضة —
    // فمفيش requests.rooms لسه، وده مش خطأ: بنقرا الصور على طول.
    if (roomsOf(request).isEmpty) {
      List<RequestPhoto> photos = <RequestPhoto>[];
      try {
        photos = await ref
            .read(requestRepositoryProvider)
            .fetchPhotos(id);
      } catch (e) {
        logError('room_place_screen._read', e);
        photos = <RequestPhoto>[];
      }
      final mine = <RequestPhoto>[
        for (final p in photos)
          if (p.roomIndex == widget.index && p.kind == 'place') p,
      ];
      if (!mounted) return;
      setState(() {
        _load = null;
        _hasPhoto = mine.isNotEmpty;
        _loading = false;
        _error = null;
      });
      final catalog = ref.read(catalogRepositoryProvider);
      for (final photo in mine) {
        if (_urls.containsKey(photo.id)) continue;
        final url = await catalog.signedUrl('request-media', photo.storagePath);
        if (!mounted) return;
        setState(() => _urls[photo.id] = url);
      }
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
    final photoId = load.room['place_photo_id'];
    setState(() {
      _load = load;
      _hasPhoto = photoId is String && photoId.isNotEmpty;
      _loading = false;
      _error = null;
    });
    final photos = await ref
        .read(requestRepositoryProvider)
        .fetchPhotos(id);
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

  Future<void> _setReady(String value) async {
    final id = _requestId;
    final previous = _ready;
    setState(() {
      _ready = value;
      _error = null;
    });
    if (id == null) return;
    final repo = ref.read(requestRepositoryProvider);
    try {
      final load = _load;
      if (load != null && load.ok) {
        // الكتابة على الأوضة: الحمولة (requests.rooms) وصف الأوضة
        // (request_rooms) في نفس النداء — مفيش مكان بيتكتب لوحده.
        final room = Map<String, dynamic>.from(load.room);
        room['place_ready'] = value;
        await saveRoom(repo, id, widget.index, room);
        if (!mounted) return;
        setState(() => _load = RoomLoad(
              requestId: load.requestId,
              rooms: <Map<String, dynamic>>[
                for (var i = 0; i < load.rooms.length; i++)
                  i == load.index ? room : load.rooms[i],
              ],
              index: load.index,
            ));
        ref.invalidate(roomRequestProvider(id));
      } else {
        // مفيش أوضة لسه: القيمة بتتكتب على الطلب لحد ما الأوضة تتسجل،
        // وبعدها بتتنقل مع الحمولة في saveJourneyRooms.
        await repo.savePlaceReady(id, value);
      }
    } catch (e) {
      logError('room_place_screen._setReady', e);
      // الحفظ فشل: الاختيار بيرجع زي ما كان، والعميل بيشوف إنه محتاج
      // يحاول تاني — مش شريحة مختارة على قيمة مش متسجلة.
      if (!mounted) return;
      setState(() {
        _ready = previous;
        _error = 'الاختيار ماحفظش، جرّب تاني';
      });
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
      final requestId = _requestId;
      if (requestId == null) return;
      setState(() => _busy = true);
      final repo = ref.read(requestRepositoryProvider);
      final id = await repo.addPhoto(
        requestId: requestId,
        bytes: await file.readAsBytes(),
        kind: 'place',
        roomIndex: widget.index,
      );
      final load = _load;
      if (load != null && load.ok) {
        final room = Map<String, dynamic>.from(load.room);
        room['place_photo_id'] = id;
        await saveRoom(repo, requestId, widget.index, room);
        ref.invalidate(roomRequestProvider(requestId));
      }
      if (!mounted) return;
      setState(() {
        _hasPhoto = true;
        _busy = false;
      });
    } catch (e) {
      logError('room_place_screen._pick', e);
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'الصورة ماحفظتش، جرّب تاني';
        });
      }
    }
  }

  /// الطلب فيه أوضة خلاص: بنكمّل على أسئلتها. مفيش أوض: بنرجع
  /// لاختيار الأوضة (ومسودات قديمة من غير أوض بتمشي على نفس المسار).
  Future<void> _goNext() async {
    final id = _requestId;
    Map<String, dynamic>? request;
    try {
      request =
          id == null ? null : await ref.read(roomRequestProvider(id).future);
    } catch (e) {
      logError('room_place_screen._goNext', e);
      if (mounted) {
        setState(() => _error =
            failureFrom(e, operation: 'room_place_screen._goNext').message);
      }
      return;
    }
    if (!mounted) return;
    if (roomsOf(request).isNotEmpty) {
      context.push('/request/$id/room/${widget.index}/questions');
      return;
    }
    if (id == null) {
      // مفيش طلب محفوظ أصلًا: الاختيار هو البداية الصح.
      context.pushReplacement('/request/new/rooms');
      return;
    }
    // الطلب موجود بس مفيهوش أوضة محفوظة (ابدأ من الكاميرا أو اختيار فاضي).
    // بنعمل الأوضة هنا من قسم الطلب ونكمّل للأسئلة، بدل ما نرجّع العميل
    // لاختيار الأوضة في نص الرحلة — الرجوع ده كان بيضيّع اللي اتكتب.
    final categoryId = request?['category_id'] as String?;
    if (categoryId == null) {
      setState(() => _error = 'الطلب مش مربوط بقسم، ابدأ الطلب من الأول.');
      return;
    }
    final rooms = roomsOf(request);
    while (rooms.length <= widget.index) {
      final n = rooms.length + 1;
      rooms.add(<String, dynamic>{
        'room_key': 'room_$n',
        'name_ar': 'أوضة $n',
        'category_id': categoryId,
      });
    }
    try {
      await ref
          .read(requestRepositoryProvider)
          .saveJourneyRooms(id, rooms, categoryId: categoryId);
    } catch (e) {
      logError('room_place_screen._goNext', e);
      if (!mounted) return;
      setState(() => _error =
          failureFrom(e, operation: 'room_place_screen._goNext').message);
      return;
    }
    if (!mounted) return;
    ref.invalidate(roomRequestProvider(id));
    context.push('/request/$id/room/${widget.index}/questions');
  }

  void _next() => _goNext();

  @override
  Widget build(BuildContext context) {
    // أي فشل قراءة بيظهر في البانر فوق المحتوى — مفيش صفحة خطأ
    // بتستبدل الخطوة، ومحتوى الاختيار بيفضل معروض.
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
                    const AppBanner(
                      message: 'مش هتقدر تصوّر دلوقتي؟ كمّل — الصورة اختيارية.',
                      tone: AppBannerTone.info,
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
