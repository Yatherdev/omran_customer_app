// شاشة اختيار الأوض — الشاشة الوحيدة اللي بتختار أوضة، في الوضعين.
//
// وضع الطلب (أوضة واحدة / فرش كامل) بيتقرا من الطلب المحفوظ نفسه،
// والاختيار المحفوظ بيترجع من الطلب مش من ذاكرة التطبيق.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/kit/app_sections.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import 'section_content.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'journey_steps.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';

final _categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

class RoomPickerScreen extends ConsumerStatefulWidget {
  const RoomPickerScreen({super.key, this.requestId, this.mode});

  /// معرّف الطلب من المسار. null أو 'new' معناها لسه مفيش مسودة.
  final String? requestId;

  /// الوضع المفروض للمسار ده. المسارات اللي بتفتح الشاشة من برة الرحلة
  /// بتبعت وضعها صريح، فمافيش وضع بيتقرا من ذاكرة قديمة.
  final OrderJourneyMode? mode;

  @override
  ConsumerState<RoomPickerScreen> createState() => _RoomPickerScreenState();
}

class _RoomPickerScreenState extends ConsumerState<RoomPickerScreen> {
  /// ترتيب العميل. مكان الأوضة في اللستة دي هو الرقم اللي على الكارت.
  final List<PickedRoom> _picked = <PickedRoom>[];

  /// أوض الطلب المحفوظ قبل كده، عشان إجابات العميل ما تضيعش لو رجع للاختيار.
  List<Map<String, dynamic>> _previous = <Map<String, dynamic>>[];

  /// معرّف الطلب: من المسار، وبيتحدّث لو المسودة اتعملت من هنا.
  String? _requestId;

  /// وضع الطلب: من الطلب المحفوظ. مش من ذاكرة التطبيق.
  bool _single = false;

  bool _restoring = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// لو فيه طلب بدأ خلاص، بنقراه ونرجّع الاختيار والوضع زي ما كانوا.
  /// المصدر هو الطلب المحفوظ، فالاختيار بيفضل صح لو التطبيق اتقفل ورجع.
  Future<void> _restore() async {
    final id = widget.requestId;
    _requestId = (id == null || id.isEmpty || id == 'new') ? null : id;
    final requestId = _requestId;
    if (requestId == null) {
      setState(() {
        // أول شاشة في الرحلة ومفيش طلب لسه: الوضع من المسار لو بعته،
        // وإلا من الذاكرة اللي «ابدأ طلب جديد» كتبها.
        final mode = widget.mode ?? ref.read(fullFurnishingProvider).mode;
        _single = mode == OrderJourneyMode.single;
        _restoring = false;
      });
      return;
    }
    try {
      final repo = ref.read(requestRepositoryProvider);
      final request = await repo.fetchRequest(requestId);
      final rooms = roomsOf(request);
      final mode = modeOf(request, ref.read(fullFurnishingProvider).mode);
      if (!mounted) return;
      // الذاكرة بتتزامن مع الطلب — مش العكس.
      ref.read(fullFurnishingProvider.notifier).state = FullFurnishingState(
        requestId: requestId,
        picked: ref.read(fullFurnishingProvider).picked,
        mode: mode,
      );
      setState(() {
        _single = mode == OrderJourneyMode.single;
        _previous = rooms;
        _picked
          ..clear()
          ..addAll(<PickedRoom>[
            for (final row in rooms)
              PickedRoom(
                roomKey: (row['room_key'] as String?) ?? '',
                categoryId: (row['category_id'] as String?) ?? '',
                nameAr: (row['name_ar'] as String?) ?? '',
              ),
          ]);
        _restoring = false;
      });
    } catch (e) {
      logError('room_picker_screen._restore', e);
      if (!mounted) return;
      setState(() {
        _previous = <Map<String, dynamic>>[];
        _restoring = false;
      });
    }
  }

  int _orderOf(String nameAr) =>
      _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim()) + 1;

  /// وضع الأوضة الواحدة: أوضة واحدة على الأكثر — الاختيار بينقل،
  /// والضغط على المختارة بيشيلها. وضع الفرش: متعدد بترتيب.
  void _toggle(String nameAr) {
    setState(() {
      final i = _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim());
      if (i >= 0) {
        _picked.removeAt(i);
      } else if (_single) {
        _picked
          ..clear()
          ..add(
            PickedRoom(
              roomKey: roomKeyFor(nameAr),
              categoryId: '',
              nameAr: nameAr,
            ),
          );
      } else {
        _picked.add(
          PickedRoom(
            roomKey: roomKeyFor(nameAr),
            categoryId: '',
            nameAr: nameAr,
          ),
        );
      }
    });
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
      final repo = ref.read(requestRepositoryProvider);
      final byName = <String, Category>{
        for (final c in rows) c.nameAr.trim(): c,
      };
      final container = omranSections.firstWhere(
        (s) => s.id == 'full_furnishing',
        orElse: () => omranSections.first,
      );
      final containerId = byName[container.title.trim()]?.id;
      final single = _single;
      final mode = single ? OrderJourneyMode.single : OrderJourneyMode.full;

      // كل أوضة بتاخد مفتاحها الثابت. في وضع الفرش القسم في الداتابيز بيتاخد
      // بالاسم ولو مش موجود قسم «فرش أثاث كامل» — أوضة النوم والدريسنج ممكن
      // يكون ليهم قسم واحد هناك، والمفتاح هو اللي بيفرّق بينهم. في وضع
      // الأوضة الواحدة القسم هو بتاع الأوضة نفسها، وده اللي بيتحط على الطلب.
      final resolved = <PickedRoom>[
        for (final room in _picked)
          PickedRoom(
            roomKey: room.roomKey,
            categoryId: single
                ? (byName[room.nameAr.trim()]?.id ?? '')
                : (byName[room.nameAr.trim()]?.id ?? containerId ?? ''),
            nameAr: room.nameAr.trim(),
          ),
      ];

      final id = _requestId ??
          await repo.createDraft(
            categoryId: single ? null : containerId,
            mode: mode,
          );
      _requestId = id;
      ref.read(fullFurnishingProvider.notifier).state = FullFurnishingState(
        requestId: id,
        picked: resolved,
        mode: mode,
      );

      // بنقرا الأوض المحفوظة دلوقتي — مش اللي على الشاشة — عشان إجابات
      // العميل اللي اتكتبت جوه الرحلة ما تضيعش لو رجع للاختيار.
      List<Map<String, dynamic>> current = _previous;
      try {
        current = roomsOf(await repo.fetchRequest(id));
      } catch (e) {
        logError('room_picker_screen._next.read', e);
        current = _previous;
      }

      // الأوض بتتحفظ بترتيب العميل، وكل أوضة بتاخد إجاباتها القديمة لو ليها.
      final rooms = roomsFor(resolved, current);

      // في وضع الأوضة الواحدة الصور اترفعت قبل ما الأوضة تتختار —
      // فبنلقطها من على الطلب (room_index = 0) ونحطها في الأوضة:
      // صور التصميم في photo_ids، وصورة المكان في place_photo_id.
      if (single && rooms.isNotEmpty) {
        try {
          final photos = await repo.fetchPhotos(id);
          rooms[0]['photo_ids'] = <String>[
            for (final p in photos)
              if (p.roomIndex == 0 && p.kind != 'place') p.id,
          ];
          for (final p in photos) {
            if (p.roomIndex == 0 && p.kind == 'place') {
              rooms[0]['place_photo_id'] = p.id;
              break;
            }
          }
        } catch (e) {
          logError('room_picker_screen._next.photos', e);
          // الصور اختيارية هنا — الأوضة تتحفظ من غيرها لو القراءة فشلت.
        }
      }

      final categoryId = single && resolved.isNotEmpty
          ? resolved.first.categoryId
          : null;

      // كتابة واحدة: الحمولة + الوضع + القسم + صفوف الوحدات.
      await repo.saveJourneyRooms(
        id,
        rooms,
        journeyMode: single ? 'single' : 'full',
        categoryId: categoryId,
      );

      // بنقرا الطلب تاني ونتأكد إن الأوض وصلت فعلًا.
      // لو ما وصلتش، بنقف هنا — مش بنمشي لشاشة فاضية.
      final saved = roomsOf(await repo.fetchRequest(id));
      if (!mounted) return;
      if (saved.length != resolved.length) {
        setState(() {
          _error = 'الاختيار ماحفظش، جرّب تاني';
          _saving = false;
        });
        return;
      }

      if (!mounted) return;
      // بعد الاختيار دايمًا: كاميرا أول أوضة، أول خطوة جوه الأوضة.
      context.push('/request/$id/room/0/camera');
    } catch (e) {
      logError('room_picker_screen._next', e);
      if (mounted) {
        setState(() {
          _error = 'الاختيار ماحفظش، جرّب تاني';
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
      if (s.id == 'full_furnishing') continue;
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
      error: (_, __) => AppFlowScaffold(
        title: 'الأوض',
        steps: plan.bar,
        step: step,
        onBack: () => goBack(context),
        body: AppErrorState(
          title: 'مش قادرين نحمّل الأوض',
          onRetry: () => ref.invalidate(_categoriesProvider),
        ),
      ),
      data: (rows) {
        final cards = _cards();
        return AppFlowScaffold(
          title: 'الأوض',
          steps: plan.bar,
          step: step,
          onBack: () => goBack(context),
          busy: _saving || _restoring,
          banner: _error == null
              ? null
              : AppBanner(
                  message: _error!,
                  tone: AppBannerTone.danger,
                  iconPaths: OmranIcons.alert,
                ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppHero(
                title: _single ? 'اختار الأوضة' : 'اختار الأوض',
                message: _single
                    ? 'اختار الأوضة اللي عايز تعملها. بعدها بنسأل أسئلتها ومقاساتها.'
                    : 'اختار أكتر من أوضة. هتمشي عليهم بالترتيب اللي تختاره، وكل أوضة بتاخد أسئلتها هي وملاحظاتها.',
              ),
              const SizedBox(height: AppSpace.x4),
              AppSectionGrid(children: cards),
            ],
          ),
          primary: AppButton(
            label: _picked.isEmpty
                ? (widget.mode == OrderJourneyMode.single
                      ? 'اختار أوضة'
                      : 'اختار الأوض')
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
      },
    );
  }
}
