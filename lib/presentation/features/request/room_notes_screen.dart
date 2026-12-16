// SCREEN 4: ملاحظات الأوضة
// آخر خطوة في كل أوضة. الصور مرقّمة فوق، والملاحظة بتتكتب في الأوضة نفسها.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../theme/app_icons.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_thumb_strip.dart';
import 'full_furnishing_journey.dart';
import 'journey_steps.dart';
import '../../../core/error_log.dart';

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
  final TextEditingController _notes = TextEditingController();
  final Map<String, String> _urls = <String, String>{};

  RoomLoad? _load;
  List<RequestPhoto> _photos = <RequestPhoto>[];
  /// «أخرى»: بعد الملاحظات على المراجعة مباشرةً.
  bool _simple = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  String get _roomName => _load?.name ?? '';

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final request =
        await ref.read(roomRequestProvider(widget.requestId).future);
    final simple = isSimpleRequest(request);
    final load = roomLoadFromRequest(
      request,
      widget.requestId,
      widget.index,
    );
    if (!mounted) return;
    setState(() => _simple = simple);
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
          .fetchPhotos(widget.requestId);
      photos = <RequestPhoto>[
        for (final p in all)
          if (p.roomIndex == widget.index) p,
      ];
    } catch (e) {
      logError('room_notes_screen._read', e);
      photos = <RequestPhoto>[];
    }
    if (!mounted) return;
    // «جرّب تاني» ميكتبش فوق ملاحظات المستخدم — بنملا المحفوظ
    // بس لو الخانة فاضية.
    if (_notes.text.isEmpty) {
      _notes.text = (load.room['notes'] as String?) ?? '';
    }
    setState(() {
      _load = load;
      _photos = photos;
      _loading = false;
      _error = null;
    });
    final catalog = ref.read(catalogRepositoryProvider);
    for (final photo in photos) {
      if (_urls.containsKey(photo.id)) continue;
      final url = await catalog.signedUrl('request-media', photo.storagePath);
      if (!mounted) return;
      setState(() => _urls[photo.id] = url);
    }
  }

  Future<void> _next() async {
    final load = _load;
    if (load == null || !load.ok) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final room = Map<String, dynamic>.from(load.room);
      room['notes'] = _notes.text.trim();
      await saveRoom(
        ref.read(requestRepositoryProvider),
        widget.requestId,
        widget.index,
        room,
      );
      ref.invalidate(roomRequestProvider(widget.requestId));
      if (!mounted) return;
      setState(() => _saving = true);
      await ref.read(roomRequestProvider(widget.requestId).future);
      if (!mounted) return;
      // الملاحظة بتتكتب كمان على صف الوحدة — الستاف بيقرا من هناك.
      await ref.read(requestRepositoryProvider).saveRoomNote(
            widget.requestId,
            widget.index,
            _notes.text,
          );
      if (load.hasNext) {
        context.replace(
          '/request/${widget.requestId}/room/${widget.index + 1}/camera',
        );
      } else if (_simple) {
        // «أخرى»: المسار القصير خلص — المراجعة على طول.
        context.replace('/request/${widget.requestId}/review');
      } else {
        // بعد آخر أوضة: الأولويات والميزانية، وبعدها الملاحظات والموعد،
        // وبعدهم المراجعة.
        context.replace('/request/${widget.requestId}/budget');
      }
    } catch (e) {
      logError('room_notes_screen._next', e);
      if (mounted) setState(() => _error = 'الملاحظات ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = _load;
    // الخطأ بيظهر في البانر جوه الشاشة — مفيش صفحة خطأ بتستبدل
    // الخطوة. لو مفيش أوضة اتقرّت أصلاً، مكان المحتوى سطر خطأ
    // مختصر + «جرّب تاني» جوه نفس الإطار.
    final ready = load != null && load.ok;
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
                      load?.error ?? 'مش قادرين نقرأ الأوضة',
                      style: AppType.caption
                          .copyWith(color: AppColors.danger),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppButtonSecondary(
                      label: 'جرّب تاني',
                      onPressed: _read,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppHero(
                      title: 'ملاحظاتك على $_roomName',
                      message:
                          'اكتب اللي يهمك في الأوضة دي. لو عندك ملاحظة على صورة معينة، اكتب رقمها زي ما هو فوق.',
                    ),
                    if (_photos.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpace.x4),
                      const AppSectionLabel('صورك'),
                      const SizedBox(height: AppSpace.x2),
                      AppThumbStrip(
                        children: <Widget>[
                          for (var i = 0; i < _photos.length; i++)
                            AppThumb(
                              number: i + 1,
                              imageUrl: _urls[_photos[i].id],
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.x4),
                    const AppSectionLabel('ملاحظاتك'),
                    const SizedBox(height: AppSpace.x2),
                    AppTextField(
                      controller: _notes,
                      hint: 'مثال: صورة رقم ٢ هي الحيطة اللي هيتحط عليها الدولاب',
                      maxLines: 5,
                    ),
                    const SizedBox(height: AppSpace.x3),
                    const AppBanner(
                      message: 'الملاحظة اختيارية. تقدر تكمّل من غيرها.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: load == null || !load.ok
            ? 'كمّل'
            : (load.hasNext
                ? 'كمّل · التالي: ${load.nextName}'
                : _simple
                    ? 'كمّل · المراجعة'
                    : 'كمّل · الأولويات والميزانية'),
        onPressed: _loading || _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}
