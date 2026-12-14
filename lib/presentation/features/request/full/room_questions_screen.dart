// مش مستخدمة في الرحلة بعد التوحيد.
// One room's questions in a single scroll: measurements (prefilled estimated),
// style chips, level cards, priorities chips, and door swing where the section
// has doors. Answers are written through the controller as they are picked.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/models/full_furnishing.dart';
import '../../../../data/section_questions.dart';
import '../../../../state/full_furnishing_controller.dart';
import '../../../../theme/app_sections.dart';
import '../../../../theme/app_tokens.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_chip.dart';
import '../../../../widgets/app_field.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_hero.dart';
import '../../../../widgets/app_level_card.dart';
import '../../../../widgets/app_section_label.dart';
import '../order_steps.dart';

const _roomsWithDoors = <String>{'dressing', 'tv'};

const _styles = <String>['مودرن', 'كلاسيك', 'مش متأكد'];

const _levelOptions = <({String id, String title, String caption})>[
  (id: 'economy', title: 'اقتصادي', caption: 'خفيف واقتصادي، مناسب لو الأوضة مش الاستخدام اليومي.'),
  (id: 'balanced', title: 'متوازن', caption: 'أثقل شوية وإحساس أحسن، وده اللي معظم الناس بتختاره.'),
  (id: 'premium', title: 'فاخر', caption: 'أثقل إحساس وأفضل خامة، وبيبان في الفرشة والدهان.'),
];

class RoomQuestionsScreen extends ConsumerStatefulWidget {
  const RoomQuestionsScreen({super.key, required this.roomId, required this.onDone});

  final String roomId;
  final VoidCallback onDone;

  @override
  ConsumerState<RoomQuestionsScreen> createState() => _RoomQuestionsScreenState();
}

class _RoomQuestionsScreenState extends ConsumerState<RoomQuestionsScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FieldSource> _sources = {};
  String? _style;
  String? _level;
  final Set<String> _picked = {};
  String? _doorSwing;
  bool _initialized = false;

  RoomDraft get _room => ref
      .read(fullFurnishingProvider)
      .rooms
      .firstWhere((r) => r.id == widget.roomId);

  String get _sectionTitle {
    for (final s in omranSections) {
      if (s.id == _room.sectionId) return s.title;
    }
    return '';
  }

  List<String> get _needs => needsBySection[_sectionTitle] ?? const <String>[];

  void _init(RoomDraft room) {
    if (_initialized) return;
    _initialized = true;
    for (final f in dimensionsFor(room.sectionId)) {
      _controllers[f.label] =
          TextEditingController(text: room.dimensions[f.label] ?? f.initial);
      _sources[f.label] = switch (room.dimensionSources[f.label]) {
        'measured' => FieldSource.measured,
        'estimated' => FieldSource.estimated,
        'unknown' => FieldSource.unknown,
        _ => f.source,
      };
    }
    _style = room.styleId;
    _level = room.levelId;
    _picked.addAll(room.priorities);
    _doorSwing = room.doorSwingId;
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(fullFurnishingProvider);
    final room = draft.rooms.firstWhere((r) => r.id == widget.roomId);
    _init(room);
    final controller = ref.read(fullFurnishingProvider.notifier);
    final fields = dimensionsFor(room.sectionId);
    final hasDoors = _roomsWithDoors.contains(room.sectionId);
    final index = draft.rooms.indexWhere((r) => r.id == room.id) + 1;

    return AppFlowScaffold(
      title: room.displayName,
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHero(
            title: room.displayName,
            message: 'أوضة ${arDigits(index)} من ${arDigits(draft.rooms.length)} — كل أوضة بتاخد أسئلتها لوحدها.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < fields.length; i++) ...[
                  if (i > 0) const AppDivider(),
                  AppMeasurementRow(
                    label: fields[i].label,
                    hint: 'سم',
                    controller: _controllers.putIfAbsent(
                      fields[i].label,
                      () => TextEditingController(text: fields[i].initial),
                    ),
                    source: _sources[fields[i].label] ?? fields[i].source,
                    optional: fields[i].optional,
                    onSourceChanged: (s) =>
                        setState(() => _sources[fields[i].label] = s),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.blockGap),
          const AppSectionLabel('الطراز'),
          const SizedBox(height: AppSpace.x2),
          Wrap(
            spacing: AppSpace.x2,
            runSpacing: AppSpace.x2,
            children: [
              for (final s in _styles)
                AppChip(
                  label: s,
                  selected: _style == s,
                  onTap: () => setState(() => _style = s),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.blockGap),
          const AppSectionLabel('مستوى الخامات'),
          const SizedBox(height: AppSpace.x2),
          for (final level in _levelOptions) ...[
            AppLevelCard(
              title: level.title,
              caption: level.caption,
              selected: _level == level.id,
              onTap: () => setState(() => _level = level.id),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
          if (_needs.isNotEmpty) ...[
            const SizedBox(height: AppSpace.blockGap),
            const AppSectionLabel('إيه المهم'),
            const SizedBox(height: AppSpace.x2),
            Wrap(
              spacing: AppSpace.x2,
              runSpacing: AppSpace.x2,
              children: [
                for (final n in _needs)
                  AppChip(
                    label: n,
                    selected: _picked.contains(n),
                    onTap: () => setState(() =>
                        _picked.contains(n) ? _picked.remove(n) : _picked.add(n)),
                  ),
                for (final p in priorities)
                  AppChip(
                    label: p,
                    selected: _picked.contains(p),
                    onTap: () => setState(() =>
                        _picked.contains(p) ? _picked.remove(p) : _picked.add(p)),
                  ),
              ],
            ),
          ],
          if (hasDoors) ...[
            const SizedBox(height: AppSpace.blockGap),
            const AppSectionLabel('فتح الأبواب'),
            const SizedBox(height: AppSpace.x2),
            for (final option in doorSwingOptions) ...[
              AppLevelCard(
                title: option.label,
                caption: option.caption,
                selected: _doorSwing == option.id,
                onTap: () => setState(() => _doorSwing = option.id),
              ),
              const SizedBox(height: AppSpace.x2),
            ],
          ],
        ],
      ),
      primary: AppButton(
        label: 'خلصت الأوض دي',
        onPressed: () {
          controller.setDimensions(
            widget.roomId,
            {for (final f in fields) f.label: _controllers[f.label]?.text.trim() ?? ''},
            {for (final f in fields) f.label: (_sources[f.label] ?? f.source).name},
          );
          if (_style != null) controller.setStyle(widget.roomId, _style!);
          if (_level != null) controller.setLevel(widget.roomId, _level!);
          controller.setPriorities(widget.roomId, _picked);
          if (hasDoors && _doorSwing != null) {
            controller.setDoorSwing(widget.roomId, _doorSwing!);
          }
          controller.markRoomDone(widget.roomId);
          widget.onDone();
        },
      ),
    );
  }
}
