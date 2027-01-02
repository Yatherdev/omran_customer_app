// خطوة «ملاحظات الصور»: خطوة لكل أوضة.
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
import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_note_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'order_steps.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';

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
  /// الكنترولرات للعرض بس. الملاحظات نفسها في الكنترولر، والحفظ عليه
  /// (٦٠٠ms بعد آخر تغيير).
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _urls = {};
  bool _loading = true;
  bool _navigating = false;
  String? _error;
  _PhotoMsg? _msg;

  String? _messageFor(AppLocalizations l10n) => switch (_msg) {
        null => _error,
        _PhotoMsg.loadNotesFailed => l10n.weCouldnTLoad5,
        _PhotoMsg.loadPhotosFailed => l10n.weCouldnTLoadPhotos,
      };

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  List<RequestPhoto> get _photos => _journey.photosOf(widget.index);

  /// بعد ملاحظات الصور: أسئلة الطراز والخامات.
  String get _nextRoute =>
      '/request/${widget.requestId}/room/${widget.index}/finish';

  @override
  void initState() {
    super.initState();
    // بيانات الرحلة في الكنترولر خلاص: الشاشة بتفتح مليانة على طول،
    // ومفيش فريم فاضي قبل ما القراءة ترجع.
    _loading = !ref.read(journeyControllerProvider(widget.requestId)).loaded;
    // روابط الصور اللي اتجهّزت قبل الانتقال: بتتفتح مليانة.
    _urls.addAll(_ctl.photoUrls);
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded || widget.index >= state.rooms.length) {
      setState(() {
        _loading = false;
        _error = state.readFailed
            ? state.errorFor(
                isArabic: AppLocalizations.of(context).localeName != 'en',
              )
            : null;
        _msg = state.readFailed ? null : _PhotoMsg.loadNotesFailed;
      });
      return;
    }
    final mine = state.photosOf(widget.index);
    // كل signedUrl بالتوازي ومعزول: صورة فاشلة بتظهر placeholder
    // من غير ما توقف أو تبطّئ باقي الصور.
    final catalog = ref.read(catalogRepositoryProvider);
    final results = await Future.wait(mine.map((p) async {
      _controllerFor(p);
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
      _urls
        ..clear()
        ..addAll(urls);
      _loading = false;
      _error = null;
      // الصور موجودة والتوقيع كله فشل: البانر بيقول للعميل يجرّب تاني.
      if (mine.isNotEmpty && urls.isEmpty) {
        _msg = _PhotoMsg.loadPhotosFailed;
      }
    });
  }

  /// كنترولر خانة صورة. بيتعمل أول ما تحتاجه (مش وقت التحميل بس) —
  /// صورة جديدة أو إعادة قراءة مش بتعمل `!` على null.
  TextEditingController _controllerFor(RequestPhoto photo) =>
      _controllers.putIfAbsent(photo.id, () {
        final c = TextEditingController(text: photo.note ?? '');
        c.addListener(() => _onTyped(photo.id));
        return c;
      });

  /// كل حرف بيتكتب في الكنترولر — الحفظ عليه هو، مش على «كمّل».
  void _onTyped(String photoId) {
    _ctl.setPhotoNote(photoId, _controllers[photoId]?.text ?? '');
  }

  Future<void> _next({required bool skip}) async {
    if (_navigating) return;
    _navigating = true;
    if (skip) {
      // «تخطّي الملاحظات» معناها إن مفيش ملاحظات هتتحفظ: بنفضّي الحقول
      // وبنمسح أي ملاحظة اتكتبت قبل ما نكمّل.
      for (final p in _photos) {
        _controllers[p.id]?.text = '';
        _ctl.setPhotoNote(p.id, '');
      }
    }
    // الحفظ في الخلفية والانتقال فوري: الكنترولر بيكمّل الحفظ وبيعيد
    // المحاولة لو فشل، فمفيش استنى نداء شبكة قبل الانتقال.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز والشريط شغال، وبعدها بننتقل.
    await _ctl.prepareStep(() => _ctl.warmPhotos(_journey.photos));
    if (!mounted) return;
    // الخطوة اللي بعد ملاحظات الصور في كل أوضة: مكان الأوضة.
    pushOnce(context, _nextRoute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // اشتراك في الكنترولر: أي تغيير في الطلب بيرسم الشاشة تاني.
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.loaded, s.rooms, s.photos)));

    // الزرار بيقول اللي بعده فعلًا: أسئلة الأوضة دي.
    final room = _journey.room(widget.index);
    final nextLabel = room.nameAr.isEmpty
        ? journeyPlan.nextLabelOf(JourneyPlan.photoNotesKey, room: widget.index)
        : null;
    return AppFlowBody(
      contentMaxWidth: kJourneyContentMaxWidth,
      footerInset: kJourneyFooterInset,
      banner: _messageFor(l10n) == null
          ? null
          : OmranBanner(
              message: _messageFor(l10n)!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: l10n.retry,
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
              ? (_messageFor(l10n) == null
                  ? AppEmptyState(
                      title: l10n.noPhotosYet,
                      message:
                          l10n.goBackPhotosUpload,
                      iconPaths: OmranIcons.image,
                      actionLabel: l10n.backPhotos,
                      onAction: () => context.pop(),
                    )
                  : Text(
                      l10n.weCouldnTShow,
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink2),
                    ))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppHero(
                      title: l10n.writeNotesEachPhoto,
                      message:
                          l10n.photosAreNumberedEach,
                    ),
                    const SizedBox(height: AppSpace.x4),
                    for (var i = 0; i < _photos.length; i++)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpace.blockGap),
                        child: AppNoteCard(
                          number: i + 1,
                          controller: _controllerFor(_photos[i]),
                          imageUrl: _urls[_photos[i].id],
                          onChanged: (_) => _onTyped(_photos[i].id),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x2),
                    OmranBanner(
                      message:
                          l10n.noPinsOrMarking,
                      tone: OmranBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: nextLabel == null
            ? l10n.continueToRoomQuestions(room.nameAr)
            : nextStepLabelFor(l10n, nextLabel),
        onPressed: _loading || _navigating ? null : () => _next(skip: false),
      ),
      secondary: AppButtonSecondary(
        label: l10n.skipNotes,
        onPressed: _loading || _navigating ? null : () => _next(skip: true),
      ),
    );
  }
}

/// رسائل الشاشة الجاهزة للعرض — بتتحوّل للغة وقت الرسم.
enum _PhotoMsg { loadNotesFailed, loadPhotosFailed }
