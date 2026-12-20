// شاشة اختيار الأوض — الشاشة الوحيدة اللي بتختار أوضة، في الوضعين.
//
// وضع الطلب (أوضة واحدة / فرش كامل) بيتقرا من الطلب المحفوظ نفسه،
// والاختيار المحفوظ بيترجع من الطلب مش من ذاكرة التطبيق.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/nav_guard.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/kit/app_sections.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import 'section_content.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'journey_controller.dart';
import 'room_category.dart';
import 'journey_steps.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../../../widgets/omran_dialogs.dart';

final _categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

class RoomPickerScreen extends ConsumerStatefulWidget {
  const RoomPickerScreen({super.key, this.requestId});

  /// معرّف الطلب من المسار. null أو 'new' معناها لسه مفيش مسودة.
  final String? requestId;

  @override
  ConsumerState<RoomPickerScreen> createState() => _RoomPickerScreenState();
}

class _RoomPickerScreenState extends ConsumerState<RoomPickerScreen> {
  /// الاختيار في الكنترولر. مكان الأوضة في اللستة دي هو الرقم على الكارت.
  List<PickedRoom> get _picked => <PickedRoom>[
        for (final room in _journey.rooms)
          PickedRoom(
            roomKey: room.roomKey,
            categoryId: room.categoryId,
            nameAr: room.nameAr,
          ),
      ];

  /// معرّف الطلب: من المسار، وبيتحدّث لو المسودة اتعملت من هنا.
  String? _requestId;

  /// آخر كتالوج اتقرا — للتحقق من القسم وقت الاختيار.
  List<Category>? _cats;

  /// اختيار الأوض بيعيش في الكنترولر حتى قبل وجود مسودة: بنستخدم مفتاح
  /// ثابت «new» لحد ما المسودة تتعمل، وبعدها بننقل الاختيار لمفتاح الطلب.
  String get _key => _requestId ?? 'new';

  JourneyState get _journey => ref.read(journeyControllerProvider(_key));

  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(_key).notifier);

  CategoryIndex get _index => CategoryIndex(<String, String>{
        for (final c in (_cats ?? const <Category>[])) c.nameAr.trim(): c.id,
      });

  bool _restoring = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// لو فيه طلب بدأ خلاص، بنقراه ونرجّع الاختيار من الكنترولر.
  Future<void> _restore() async {
    final id = widget.requestId;
    final routeId = (id == null || id.isEmpty || id == 'new') ? null : id;
    _requestId = routeId;
    if (_requestId == null) {
      setState(() => _restoring = false);
      return;
    }
    await ref.read(journeyControllerProvider(_requestId!).notifier).load();
    if (!mounted) return;
    setState(() => _restoring = false);
  }

  int _orderOf(String nameAr) =>
      _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim()) + 1;

  /// الاختيار بينقل: الضغط على أوضة تانية بيختارها مكان اللي قبلها،
  /// والضغط على المختارة بيشيلها.
  void _toggle(String nameAr) {
    final ctl = _ctl;
    final at = _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim());
    if (at >= 0) {
      // العميل شالها بنفسه — دي الحالة الوحيدة اللي أوضة بتتشال فيها.
      ctl.removeRoom(_picked[at].roomKey);
      return;
    }
    // الاختيار بينقل: اللي كان مختار بيتشال.
    for (final old in _picked) {
      ctl.removeRoom(old.roomKey);
    }
    // مفيش بوابة هنا: الاختيار بيتسجل فورًا. القسم بيتحدد على السيرفر
    // من اسم الأوضة، ولو الكتالوج مش متاح في اللحظة دي مش مشكلة.
    ctl.pickRoom(
      PickedRoom(
        roomKey: roomKeyFor(nameAr),
        categoryId: _index.idFor(nameAr, roomKey: roomKeyFor(nameAr)) ?? '',
        nameAr: nameAr,
      ),
    );
    setState(() => _error = null);
  }

  // الشرح تحت اسم الأوضة هو وصف القسم بكلام العميل (s.caption)،
  // مش تعداد حقول.
  /// العدد بالكلام، زي ما التصميم المعتمد بيقرا. الرقم من اللستة، مش مكتوب بإيد.
  String _countLabel(int n) {
    switch (n) {
      case 1:
        return 'أوضة واحدة';
      case 2:
        return 'أوضتين';
      case 3:
        return 'تلات أوض';
      case 4:
        return 'أربع أوض';
      case 5:
        return 'خمس أوض';
      case 6:
        return 'ست أوض';
      default:
        return 'أوض';
    }
  }

  Future<void> _next(List<Category> rows) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // الكتالوج ممكن يكون وقع وقت فتح الشاشة — بنجيبه تاني هنا.
      final cats = rows.isEmpty
          ? await ref.read(catalogRepositoryProvider).fetchCategories()
          : rows;
      _cats = cats;
      final picked = _picked;
      if (picked.isEmpty) {
        setState(() {
          _error = 'اختار أوضة الأول';
          _saving = false;
        });
        return;
      }
      // القسم بيتحل من الكتالوج قبل أي حفظ: السيرفر بيرفض أوضة من غير قسم.
      final resolved = <PickedRoom>[
        for (final room in picked)
          PickedRoom(
            roomKey: room.roomKey,
            categoryId: _index
                    .idFor(room.nameAr, roomKey: room.roomKey)
                    ?.trim() ??
                room.categoryId.trim(),
            nameAr: room.nameAr,
          ),
      ];
      final missing = <String>[
        for (final room in resolved)
          if (room.categoryId.isEmpty) room.nameAr,
      ];
      if (missing.isNotEmpty) {
        setState(() {
          _error = 'مش قادرين نحدد قسم ${missing.first} دلوقتي، جرّب تاني.';
          _saving = false;
        });
        return;
      }
      var id = _requestId;
      if (id == null) {
        // المسودة بتتعمل بقسمها من أول لحظة.
        id = await ref.read(requestRepositoryProvider).createDraft(
              categoryId: resolved.first.categoryId,
            );
        _requestId = id;
      }
      final ctl = ref.read(journeyControllerProvider(id).notifier);
      // الاختيار اللي اتسجل قبل المسودة بيتنقل لمفتاح الطلب.
      for (final room in resolved) {
        ctl.pickRoom(room);
      }
      for (var i = 0; i < resolved.length; i++) {
        ctl.setRoomCategory(i, resolved[i].categoryId);
      }
      final saved = await ctl.flush();
      if (!saved) {
        // أوضة مش محفوظة = رحلة كاملة بتضيع. بنوقف هنا ونقول السبب.
        if (!mounted) return;
        setState(() {
          _error = ctl.lastError ?? 'مش قادرين نحفظ الاختيار، جرّب تاني.';
          _saving = false;
        });
        return;
      }
      if (mounted) setState(() {});
      if (!mounted) return;
      // بعد الاختيار دايمًا: كاميرا أول أوضة.
      pushOnce(context, '/request/$id/room/0/camera');
    } catch (e) {
      logError('room_picker_screen._next', e);
      if (mounted) {
        setState(() {
          _error = 'مش قادرين نحفظ الاختيار، جرّب تاني.';
          _saving = false;
        });
      }
    } finally {
      if (mounted && _error == null) setState(() => _saving = false);
    }
  }

  /// كروت الأوض: كل أقسام الكِت. أوضة النوم والدريسنج أقسام منفصلة أصلاً.
  List<Widget> _cards() {
    final cards = <Widget>[];
    for (final s in omranSections) {
      final name = s.title.trim();
      cards.add(
        AppSectionCard(
          title: s.title,
          caption: s.caption,
          icon: s.icon,
          selected: _orderOf(name) > 0,
          badge: _orderOf(name) > 0 ? arDigits(_orderOf(name)) : null,
          onTap: () => _toggle(name),
        ),
      );
    }
    return cards;
  }

  @override
  Widget build(BuildContext context) {
    // الاشتراك هنا هو اللي بيخلي علامة الاختيار والترقيم يظهروا فورًا.
    ref.watch(journeyControllerProvider(_key));
    final async = ref.watch(_categoriesProvider);
    final plan = journeyPlanOf(ref, _requestId);
    final step = plan.stepOf(JourneyPlan.roomsKey);
    return async.when(
      loading: () => AppFlowScaffold(
        title: 'الأوض',
        steps: plan.bar,
        step: step,
        onBack: () => goBack(context),
        body: const AppSkeletonList(rows: 4),
      ),
      // فشل تحميل الكتالوج مش بيوقف الشاشة: الكروت من القائمة المحلية،
      // والـid بيتجاب تاني وقت الحفظ.
      error: (_, __) => _build(const <Category>[]),
      data: _build,
    );
  }

  Widget _build(List<Category> rows) {
    // الكتالوج اللي الشاشة شايفاه هو اللي بيحدد قسم الأوضة وقت الاختيار.
    // قبل كده كان بيتحفظ جوّه «كمّل» بس، فأول اختيار كان دايمًا من غير قسم
    // والسيرفر كان يرفض الحفظ.
    if (rows.isNotEmpty) _cats = rows;
    final cards = _cards();
    final plan = journeyPlanOf(ref, _requestId);
    final step = plan.stepOf(JourneyPlan.roomsKey);
    return AppFlowScaffold(
      title: 'الأوض',
      steps: plan.bar,
      step: step,
      onBack: () => goBack(context),
      busy: _saving || _restoring,
          banner: _error == null
              ? null
              : OmranBanner(
                  message: _error!,
                  tone: OmranBannerTone.danger,
                  iconPaths: OmranIcons.alert,
                ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppHero(
                title: 'اختار الأوضة',
                message:
                    'اختار الأوضة اللي عايز تعملها. بعدها بنسأل أسئلتها ومقاساتها.',
              ),
              const SizedBox(height: AppSpace.x4),
              AppSectionGrid(children: cards),
            ],
          ),
          primary: AppButton(
            label: _picked.isEmpty
                ? 'اختار أوضة'
                : 'كمّل لتصوير الأوض · ${_countLabel(_picked.length)}',
            onPressed: _picked.isEmpty || _saving || _restoring
                ? null
                : () => _next(rows),
          ),
          secondary: AppButtonSecondary(
            label: 'رجوع للرئيسية',
            onPressed: () => goBack(context),
          ),
    );
  }
}
