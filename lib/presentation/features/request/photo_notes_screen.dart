// خطوة «ملاحظات الصور»: خطوة لكل أوضة في الوضعين (أوضة واحدة / فرش كامل).
//
// الصور اللي على الشاشة صور الأوضة دي بس (room_index = index)، وكل ملاحظة
// بتتحفظ على صورتها عشان المسعّر يقرا الملاحظة مع الصورة نفسها.
// الشاشة جوه RoomFlowShell: الهيدر وشريط الخطوات بيتعملوا في الشِل،
// واللي هنا المحتوى والزرارين بس.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_note_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import 'journey_steps.dart';
import 'order_steps.dart';
import '../../../core/theme/theme.dart';

class PhotoNotesScreen extends ConsumerStatefulWidget {
  const PhotoNotesScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;

  /// مكان الأوضة في ترتيب العميل، من الصفر.
  final int index;

  @override
  ConsumerState<PhotoNotesScreen> createState() => _PhotoNotesScreenState();
}

class _PhotoNotesScreenState extends ConsumerState<PhotoNotesScreen> {
  /// الحفظ بعد ما العميل يسيب الخانة: بنستنى نص ثانية بعد آخر حرف
  /// بدل ما نكتب على السيرفر مع كل حرف.
  static const _saveDelay = Duration(milliseconds: 600);

  final Map<String, TextEditingController> _controllers = {};

  /// آخر نص اتحفظ لكل صورة، عشان ما نكتبش نفس الملاحظة مرتين.
  final Map<String, String> _saved = {};

  /// الحفظ اللي مستني: صورة واحدة ليها مؤقت واحد، وأي حرف جديد بيلغيه.
  final Map<String, Timer> _pending = {};
  final Map<String, String> _urls = {};
  List<RequestPhoto> _photos = <RequestPhoto>[];
  bool _loading = true;
  bool _saving = false;
  bool _navigating = false;
  String? _error;

  String get _cameraRoute =>
      '/request/${widget.requestId}/room/${widget.index}/camera';

  String get _placeRoute =>
      '/request/${widget.requestId}/room/${widget.index}/place';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void deactivate() {
    // العميل خرج من الشاشة (باك أو تنقّل) قبل ما مؤقت الحفظ يخلص:
    // بنكتب اللي مستني على طول، عشان آخر كتابة ما تضيعش.
    _flushPending();
    super.deactivate();
  }

  @override
  void dispose() {
    for (final t in _pending.values) {
      t.cancel();
    }
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    List<RequestPhoto> photos;
    try {
      photos = await ref
          .read(requestRepositoryProvider)
          .fetchPhotos(widget.requestId);
    } catch (e) {
      logError('photo_notes_screen._load.fetchPhotos', e);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'مش قادرين نحمّل ملاحظاتك، جرّب تاني';
      });
      return;
    }
    final mine = <RequestPhoto>[
      for (final p in photos)
        if (p.roomIndex == widget.index) p,
    ];
    // كل signedUrl بالتوازي ومعزول: صورة فاشلة بتظهر placeholder
    // من غير ما توقف أو تبطّئ باقي الصور.
    final catalog = ref.read(catalogRepositoryProvider);
    final results = await Future.wait(mine.map((p) async {
      _controllers.putIfAbsent(
          p.id, () => TextEditingController(text: p.note ?? ''));
      _saved.putIfAbsent(p.id, () => (p.note ?? '').trim());
      try {
        final url = await catalog.signedUrl('request-media', p.storagePath);
        return MapEntry(p.id, url);
      } catch (e) {
        logError('photo_notes_screen._load.signedUrl', e);
        return null;
      }
    }));
    final urls = <String, String>{
      for (final r in results)
        if (r != null) r.key: r.value,
    };
    if (!mounted) return;
    setState(() {
      _photos = mine;
      _urls
        ..clear()
        ..addAll(urls);
      _loading = false;
      _error = null;
      // الصور موجودة والتوقيع كله فشل: البانر بيقول للعميل يجرّب تاني.
      if (mine.isNotEmpty && urls.isEmpty) {
        _error = 'مش قادرين نحمّل صورك، جرّب تاني';
      }
    });
  }

  /// حفظ ملاحظة صورة واحدة، بس لو اتغيّرت عن آخر حفظ.
  /// [quiet] معناها من غير واجهة: بيتنادى وقت الخروج من الشاشة.
  Future<bool> _saveOne(RequestPhoto photo, {bool quiet = false}) async {
    _pending.remove(photo.id)?.cancel();
    final text = _controllers[photo.id]?.text.trim() ?? '';
    if (text == (_saved[photo.id] ?? '')) return true;
    try {
      await ref
          .read(requestRepositoryProvider)
          .updatePhotoNote(photo.id, text.isEmpty ? null : text);
      _saved[photo.id] = text;
      return true;
    } catch (e) {
      logError('photo_notes_screen._saveOne', e);
      if (!quiet && mounted) {
        setState(() => _error = 'الملاحظات ماحفظتش، جرّب تاني');
      }
      return false;
    }
  }

  /// بيكتب كل حفظ مستني دلوقتي، من غير ما ينتظر ومن غير واجهة.
  void _flushPending() {
    if (_pending.isEmpty) return;
    final ids = _pending.keys.toList();
    for (final id in ids) {
      _pending.remove(id)?.cancel();
      for (final p in _photos) {
        if (p.id == id) {
          unawaited(_saveOne(p, quiet: true));
          break;
        }
      }
    }
  }

  /// الكتابة بتحفظ مرة واحدة بعد ما العميل يسيب الخانة.
  void _queueSave(RequestPhoto photo) {
    _pending.remove(photo.id)?.cancel();
    _pending[photo.id] = Timer(_saveDelay, () {
      _saveOne(photo);
    });
  }

  /// حفظ كل ملاحظات الأوضة. بيرجع false لو فيه حفظ فشل، وساعتها
  /// العميل مايعديش، عشان ما يبعتش طلب بملاحظات ضايعة.
  Future<bool> _saveAll() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    var ok = true;
    try {
      for (final p in _photos) {
        final saved = await _saveOne(p);
        if (!saved) {
          ok = false;
          break;
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    return ok;
  }

  Future<void> _next({required bool skip}) async {
    // ضغطة مزدوجة على «كمّل» أو «تخطّى» كانت بتفتح الخطوة مرتين.
    if (_navigating) return;
    _navigating = true;
    if (!skip) {
      final ok = await _saveAll();
      if (!mounted) return;
      if (!ok) {
        _navigating = false;
        return;
      }
    }
    if (!mounted) return;
    // الخطوة اللي بعد ملاحظات الصور في كل أوضة: مكان الأوضة.
    context.replace(_placeRoute);
  }

  @override
  Widget build(BuildContext context) {
    // الزرار بيقول اللي بعده فعلًا، من نفس خطة الرحلة (مش نص ثابت).
    final nextLabel = journeyPlanOf(ref, widget.requestId)
        .nextLabelOf(JourneyPlan.photoNotesKey, room: widget.index);
    return AppFlowBody(
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: () {
                setState(() => _error = null);
                _load();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 3)
          : _photos.isEmpty
              // الحالة الفاضية للحالة الحقيقية بس: التحميل نجح ومفيش صور.
              // لو التحميل فشل، البانر فوق هو اللي بيقول الخطأ.
              ? (_error == null
                  ? AppEmptyState(
                      title: 'مفيش صور لسه',
                      message:
                          'ارجع للصور وارفع صورة واحدة على الأقل، وبعدها تكتب ملاحظتك عليها.',
                      iconPaths: OmranIcons.image,
                      actionLabel: 'ارجع للصور',
                      onAction: () => context.replace(_cameraRoute),
                    )
                  : Text(
                      'مش قادرين نعرض صورك دلوقتي، جرّب تاني من فوق.',
                      style: AppType.of(context).caption.copyWith(color: AppColors.ink2),
                    ))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHero(
                      title: 'اكتب ملاحظاتك على كل صورة',
                      message:
                          'النظام رقّم صورك. تحت كل صورة خانة بسيطة — اكتب اللي عاجبك أو اللي عايز تغيّره، ولو مفيش حاجة سيبها فاضية.',
                    ),
                    const SizedBox(height: AppSpace.x4),
                    for (var i = 0; i < _photos.length; i++)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpace.blockGap),
                        child: AppNoteCard(
                          number: i + 1,
                          controller: _controllers[_photos[i].id]!,
                          imageUrl: _urls[_photos[i].id],
                          onChanged: (_) => _queueSave(_photos[i]),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x2),
                    const AppBanner(
                      message:
                          'مفيش دبابيس ولا تعليم على الصورة. رقم الصورة وملاحظتك، وخلاص — تقدر ترجع تعدّل في أي وقت قبل الإرسال.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: nextStepLabel(nextLabel),
        onPressed: _loading || _navigating ? null : () => _next(skip: false),
      ),
      secondary: AppButtonSecondary(
        label: 'تخطّى الملاحظات',
        onPressed: _loading || _navigating ? null : () => _next(skip: true),
      ),
    );
  }
}
