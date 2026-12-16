// SCREEN 2 — ملاحظاتك
// One note per photo, numbered, skippable. Replaces photo_review_screen.dart
// (its route is removed: place photos now live on the place screen).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'journey_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_note_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../core/error_log.dart';

class PhotoNotesScreen extends ConsumerStatefulWidget {
  const PhotoNotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<PhotoNotesScreen> createState() => _PhotoNotesScreenState();
}

class _PhotoNotesScreenState extends ConsumerState<PhotoNotesScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _urls = {};
  List<RequestPhoto> _photos = [];
  bool _loading = true;
  bool _saving = false;
  bool _navigating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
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
    // fetchPhotos لوحده: لو فشل هو بس هو اللي يعرض البانر.
    List<RequestPhoto> photos;
    try {
      photos = await ref
          .read(requestRepositoryProvider)
          .fetchPhotos(widget.requestId);
    } catch (e) {
      logError('photo_notes_screen._load.fetchPhotos', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل ملاحظاتك، جرّب تاني';
        });
      }
      return;
    }
    // كل signedUrl بالتوازي ومعزول: صورة فاشلة بتظهر placeholder
    // من غير ما توقف أو تبطّئ باقي الصور. البانر بيظهر بس لو كل
    // التوقيعات فشلت.
    final catalog = ref.read(catalogRepositoryProvider);
    final results = await Future.wait(photos.map((p) async {
      _controllers.putIfAbsent(
          p.id, () => TextEditingController(text: p.note ?? ''));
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
    final signedOk = urls.length;
    if (!mounted) return;
    setState(() {
      _photos = photos;
      _urls
        ..clear()
        ..addAll(urls);
      _loading = false;
      // أول تحميل ناجح بيمسح أي إيرور قديم.
      _error = null;
      if (photos.isNotEmpty && signedOk == 0) {
        _error = 'مش قادرين نحمّل ملاحظاتك، جرّب تاني';
      }
    });
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    try {
      final repo = ref.read(requestRepositoryProvider);
      for (final p in _photos) {
        final text = _controllers[p.id]?.text.trim() ?? '';
        if (text != (p.note ?? '')) {
          await repo.updatePhotoNote(p.id, text.isEmpty ? null : text);
        }
      }
    } catch (e) {
      logError('photo_notes_screen._saveAll', e);
      if (mounted) setState(() => _error = 'الملاحظات ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _next({required bool skip}) async {
    // ضغطة مزدوجة على «كمّل» أو «تخطّى» كانت بتفتح الخطوة مرتين.
    if (_navigating) return;
    _navigating = true;
    if (!skip) {
      await _saveAll();
      if (!mounted) return;
      // ماحفظتش — مايعديش ويسيب المستخدم يصلّح. الـ banner بيعرض الخطأ.
      if (_error != null) {
        _navigating = false;
        return;
      }
    }
    if (!mounted) return;
    // الخطوة التانية في وضع الأوضة الواحدة: بعدها صورة المكان على طول.
    // replace مش push: الخطوة الجديدة بتحل مكان الحالية ومفيش تراكم.
    context.replace('/request/${widget.requestId}/room/0/place');
  }

  @override
  Widget build(BuildContext context) {
    final plan = journeyPlanOf(ref, widget.requestId);
    return AppFlowScaffold(
      title: 'ملاحظاتك',
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.photoNotesKey),
      onBack: () => context.pop(),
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
              ? AppEmptyState(
                  title: 'مفيش صور لسه',
                  message: 'ارجع للصور وارفع صورة واحدة على الأقل، وبعدها تكتب ملاحظتك عليها.',
                  iconPaths: OmranIcons.image,
                  actionLabel: 'ارجع للصور',
                  onAction: () => context.pop(),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHero(
                      title: 'اكتب ملاحظاتك على كل صورة',
                      message: 'النظام رقّم صورك. تحت كل صورة خانة بسيطة — اكتب اللي عاجبك أو اللي عايز تغيّره، ولو مفيش حاجة سيبها فاضية.',
                    ),
                    const SizedBox(height: AppSpace.x4),
                    for (var i = 0; i < _photos.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
                        child: AppNoteCard(
                          number: i + 1,
                          controller: _controllers[_photos[i].id]!,
                          imageUrl: _urls[_photos[i].id],
                          onChanged: (_) => _saveAll(),
                        ),
                      ),
                    const SizedBox(height: AppSpace.x2),
                    const AppBanner(
                      message: 'مفيش دبابيس ولا تعليم على الصورة. رقم الصورة وملاحظتك، وخلاص — تقدر ترجع تعدّل في أي وقت قبل الإرسال.',
                      tone: AppBannerTone.info,
                      iconPaths: OmranIcons.info,
                    ),
                  ],
                ),
      primary: AppButton(
        label: 'كمّل للقسم',
        onPressed: _loading || _navigating ? null : () => _next(skip: false),
      ),
      secondary: AppButtonSecondary(
        label: 'تخطّى الملاحظات',
        onPressed: _loading || _navigating ? null : () => _next(skip: true),
      ),
    );
  }
}
