// ملاحظات الأوضة
// آخر خطوة في كل أوضة. الصور مرقّمة فوق، والملاحظة بتتكتب في الأوضة نفسها.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../core/nav_guard.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'room_journey.dart';
import 'journey_controller.dart';
import 'room_localization.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';

class RoomNotesScreen extends ConsumerStatefulWidget {
  const RoomNotesScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;
  final int index;

  @override
  ConsumerState<RoomNotesScreen> createState() => _RoomNotesScreenState();
}

class _RoomNotesScreenState extends ConsumerState<RoomNotesScreen> {
  // مفيش بيانات طلب في الشاشة: الملاحظة والصور من الكنترولر.
  final TextEditingController _notes = TextEditingController();
  final Map<String, String> _urls = <String, String>{};
  bool _loading = true;
  String? _error;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);
  List<RequestPhoto> get _photos => _journey.photosOf(widget.index);
  String get _roomName => _room.nameAr;

  @override
  void initState() {
    super.initState();
    // روابط الصور اللي اتجهّزت قبل الانتقال: بتتفتح مليانة.
    _urls.addAll(_ctl.photoUrls);
    _notes.addListener(_onTyped);
    _read();
  }

  @override
  void dispose() {
    _notes.removeListener(_onTyped);
    _notes.dispose();
    super.dispose();
  }

  /// كل حرف بيتكتب في الكنترولر — الحفظ عليه هو (مش على زرار).
  void _onTyped() => _ctl.setRoomNotes(widget.index, _notes.text);

  Future<void> _read() async {
    await _ctl.ensureRead();
    if (!mounted) return;
    final state = _journey;
    if (!state.loaded || state.readFailed) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context).requestReadError;
      });
      return;
    }
    // «جرّب تاني» ميكتبش فوق ملاحظات المستخدم — بنملا المحفوظ
    // بس لو الخانة فاضية.
    if (_notes.text.isEmpty) _notes.text = _room.notes;
    setState(() {
      _loading = false;
      _error = null;
    });
    final catalog = ref.read(catalogRepositoryProvider);
    for (final photo in _photos) {
      if (_urls.containsKey(photo.id)) continue;
      final url = await catalog.signedUrl('request-media', photo.storagePath);
      if (!mounted) return;
      setState(() => _urls[photo.id] = url);
    }
  }

  Future<void> _next() async {
    _ctl.setRoomNotes(widget.index, _notes.text);
    // الحفظ في الخلفية والانتقال فوري: البيانات في الكنترولر،
    // ولو الحفظ فشل بيرجع يحاول لوحده.
    unawaited(_ctl.flush());
    // الخطوة الجاية بتتجهّز والشريط شغال، وبعدها بننتقل.
    await _ctl.prepareStep(_ctl.ensureRead);
    if (!mounted) return;
    // بعد الملاحظات: الأولويات والميزانية، وبعدها المراجعة. الرحلة أوضة
    // واحدة، فمفيش أوضة تانية بعدها. (المواعيد اتشالت من الرحلة.)
    pushOnce(context, '/request/${widget.requestId}/budget');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    // جوه الجملة: «Your notes on the kitchen».
    final roomInSentence = localizedRoomInSentence(
      l10n,
      roomKey: _room.roomKey,
      nameAr: _roomName,
      isArabic: isArabic,
    );
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(
      journeyControllerProvider(widget.requestId).select(
        (s) => (s.loaded, s.rooms, s.photos, s.save == JourneySave.saving),
      ),
    );
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان المحتوى سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    return AppFlowBody(
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: l10n.retry,
              onAction: () {
                setState(() => _error = null);
                _read();
              },
            ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : !ready
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.roomNotFoundInRequest,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.danger),
                ),
                const SizedBox(height: AppSpace.x2),
                AppButtonSecondary(label: l10n.retry, onPressed: _read),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppHero(
                  title: l10n.roomNotesTitle(roomInSentence),
                  message: l10n.roomNotesMessage,
                ),
                if (_photos.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpace.x4),
                  AppSectionLabel(l10n.yourPhotos),
                  const SizedBox(height: AppSpace.x2),
                  AppThumbStrip(
                    children: <Widget>[
                      for (var i = 0; i < _photos.length; i++)
                        AppThumb(number: i + 1, imageUrl: _urls[_photos[i].id]),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.x4),
                AppSectionLabel(l10n.yourNotes),
                const SizedBox(height: AppSpace.x2),
                AppTextField(
                  controller: _notes,
                  hint: l10n.roomNotesHint,
                  maxLines: 5,
                ),
                const SizedBox(height: AppSpace.x3),
                OmranBanner(
                  message: l10n.roomNoteOptional,
                  tone: OmranBannerTone.info,
                  iconPaths: OmranIcons.info,
                ),
              ],
            ),
      primary: AppButton(
        label: !ready ? l10n.continueText : l10n.continueToBudget,
        onPressed: _loading || _journey.save == JourneySave.saving
            ? null
            : _next,
      ),
      secondary: AppButtonSecondary(
        label: l10n.back,
        onPressed: () => goBack(context),
      ),
    );
  }
}
