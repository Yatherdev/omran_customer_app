// SCREEN 1: الأوض (the rooms inside «فرش أثاث كامل»)
// اختيار متعدد بترتيب ظاهر. أوضة النوم والدريسنج أوضتين منفصلتين.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_sections.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'order_steps.dart';
import 'section_content.dart';

final _categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

class RoomPickerScreen extends ConsumerStatefulWidget {
  const RoomPickerScreen({super.key});

  @override
  ConsumerState<RoomPickerScreen> createState() => _RoomPickerScreenState();
}

class _RoomPickerScreenState extends ConsumerState<RoomPickerScreen> {
  /// ترتيب العميل. مكان الأوضة في اللستة دي هو الرقم اللي على الكارت.
  final List<PickedRoom> _picked = <PickedRoom>[];

  /// أوض الطلب المحفوظ قبل كده، عشان إجابات العميل ما تضيعش لو رجع للاختيار.
  List<Map<String, dynamic>> _previous = <Map<String, dynamic>>[];

  bool _restoring = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// لو فيه طلب بدأ خلاص، بنقرا أوضه ونرجّع الاختيار زي ما كان.
  Future<void> _restore() async {
    final state = ref.read(fullFurnishingProvider);
    final requestId = state.requestId;
    if (requestId == null) {
      setState(() => _restoring = false);
      return;
    }
    try {
      final request = await ref
          .read(requestRepositoryProvider)
          .fetchRequest(requestId);
      final rooms = roomsOf(request);
      if (!mounted) return;
      setState(() {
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _previous = <Map<String, dynamic>>[];
        _restoring = false;
      });
    }
  }

  int _orderOf(String nameAr) =>
      _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim()) + 1;

  void _toggle(String nameAr) {
    setState(() {
      final i = _picked.indexWhere((e) => e.nameAr.trim() == nameAr.trim());
      if (i >= 0) {
        _picked.removeAt(i);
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

  /// الشرح تحت اسم الأوضة بيتحسب من حقولها، مش مكتوب بإيد.
  String _caption(String nameAr) {
    final n = fieldsForRoom(nameAr).length;
    if (n == 1) return 'حقل واحد';
    if (n == 2) return 'حقلين';
    return '${arDigits(n)} حقول';
  }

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

      // كل أوضة بتاخد مفتاحها الثابت. القسم في الداتابيز بيتاخد بالاسم لو موجود،
      // وإلا قسم «فرش أثاث كامل» — أوضة النوم والدريسنج ممكن يكون ليهم قسم واحد
      // هناك، والمفتاح هو اللي بيفرّق بينهم.
      final resolved = <PickedRoom>[
        for (final room in _picked)
          PickedRoom(
            roomKey: room.roomKey,
            categoryId: byName[room.nameAr.trim()]?.id ?? containerId ?? '',
            nameAr: room.nameAr.trim(),
          ),
      ];

      final existing = ref.read(fullFurnishingProvider).requestId;
      final id = existing ??
          await repo.createDraft(categoryId: containerId);
      ref.read(fullFurnishingProvider.notifier).state = FullFurnishingState(
        requestId: id,
        picked: resolved,
      );

      // بنقرا الأوض المحفوظة دلوقتي — مش اللي على الشاشة — عشان إجابات
      // العميل اللي اتكتبت جوه الرحلة ما تضيعش لو رجع للاختيار.
      List<Map<String, dynamic>> current = _previous;
      try {
        current = roomsOf(await repo.fetchRequest(id));
      } catch (_) {
        current = _previous;
      }

      // الأوض بتتحفظ بترتيب العميل، وكل أوضة بتاخد إجاباتها القديمة لو ليها.
      final rooms = roomsFor(resolved, current);
      await repo.updateFields(id, <String, dynamic>{'rooms': rooms});

      // بنقرا الطلب تاني ونتأكد إن الأوض وصلت فعلًا.
      // لو ما وصلتش، بنقف هنا — مش بنمشي لشاشة فاضية.
      final saved = roomsOf(await repo.fetchRequest(id));
      if (saved.length != resolved.length) {
        setState(() {
          _error = 'الاختيار ماحفظش، جرّب تاني';
          _saving = false;
        });
        return;
      }

      if (!mounted) return;
      context.push('/request/$id/room/0/camera');
    } catch (_) {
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

  /// كروت الأوض: كل أقسام الكِت، والقسم المدمج بيتقسم لكارتين.
  List<Widget> _cards() {
    final cards = <Widget>[];
    for (final s in omranSections) {
      if (s.id == 'full_furnishing') continue;
      if (s.title.trim() == 'غرفة نوم ودريسنج') {
        for (final name in const <String>['أوضة نوم', 'دريسنج']) {
          cards.add(
            AppSectionCard(
              title: name,
              caption: _caption(name),
              icon: s.icon,
              selected: _orderOf(name) > 0,
              badge: _orderOf(name) > 0 ? arDigits(_orderOf(name)) : null,
              onTap: () => _toggle(name),
            ),
          );
        }
        continue;
      }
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
    return async.when(
      loading: () => const _PickerShell(body: AppSkeletonList(rows: 4)),
      error: (_, __) => _PickerShell(
        body: AppErrorState(
          title: 'مش قادرين نحمّل الأوض',
          onRetry: () => ref.invalidate(_categoriesProvider),
        ),
      ),
      data: (rows) {
        final cards = _cards();
        return AppFlowScaffold(
          title: 'الأوض',
          steps: OrderSteps.single,
          step: 1,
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
              const AppHero(
                title: 'اختار الأوض',
                message:
                    'اختار أكتر من أوضة. هتمشي عليهم بالترتيب اللي تختاره، وكل أوضة بتاخد أسئلتها هي وملاحظاتها.',
              ),
              const SizedBox(height: AppSpace.x4),
              AppSectionGrid(children: cards),
            ],
          ),
          primary: AppButton(
            label: _picked.isEmpty
                ? 'كمّل'
                : 'كمّل · ${_countLabel(_picked.length)}',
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

class _PickerShell extends StatelessWidget {
  const _PickerShell({required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'الأوض',
      steps: OrderSteps.single,
      step: 1,
      onBack: () => goBack(context),
      body: body,
    );
  }
}
