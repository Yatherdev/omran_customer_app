// مش مستخدمة في الرحلة بعد التوحيد.
// Full-furnishing room picker: pick rooms, add a second room of the same
// type, name them per section, then answer each room on its own.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../state/full_furnishing_controller.dart';
import '../../../../theme/app_sections.dart';
import '../../../../theme/app_tokens.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_chip.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_hero.dart';
import '../../../../widgets/app_photo_tile.dart';
import '../../../../widgets/app_section_label.dart';
import '../order_steps.dart';

class FullRoomsScreen extends ConsumerWidget {
  const FullRoomsScreen({super.key, required this.onDone, this.onBack});

  final VoidCallback onDone;
  final VoidCallback? onBack;

  static const _pickable = <String>[
    'bedroom',
    'dressing',
    'kids',
    'sofa',
    'dining',
    'tv',
    'kitchen',
  ];

  static String _titleOf(String sectionId) {
    for (final s in omranSections) {
      if (s.id == sectionId) return s.title;
    }
    return sectionId;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(fullFurnishingProvider);
    final controller = ref.read(fullFurnishingProvider.notifier);

    return AppFlowScaffold(
      title: 'الأوض',
      steps: OrderSteps.single, step: 1,
      onBack: onBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'اختار الأوض اللي هتتفرش',
            message: 'كل أوضة بتتملى لوحدها وبتاخد مسارها، والطلب في الآخر بيطلع واحد.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          if (draft.rooms.isNotEmpty) ...[
            const AppSectionLabel('أوضك'),
            const SizedBox(height: AppSpace.x2),
            AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < draft.rooms.length; i++) ...[
                    if (i > 0) const AppDivider(),
                    AppKeyValueRow(
                      label: draft.rooms[i].displayName,
                      value: draft.rooms[i].done ? 'خلصت' : 'لسه',
                      valueStyle: AppType.summaryEdit,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.blockGap),
          ],
          const AppSectionLabel('زوّد أوضة'),
          const SizedBox(height: AppSpace.x2),
          Wrap(
            spacing: AppSpace.x2,
            runSpacing: AppSpace.x2,
            children: [
              for (final id in _pickable)
                AppChip(
                  label: _titleOf(id),
                  onTap: () => controller.addRoom(id),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppAddTile(
            label: 'زوّد أوضة تانية',
            onTap: () => _showRoomSheet(context, controller),
          ),
        ],
      ),
      primary: AppButton(
        label: 'ابدأ أسئلة الأوض',
        onPressed: draft.isEmpty ? null : onDone,
      ),
      secondary: AppButtonSecondary(label: 'رجوع للصور والملاحظات', onPressed: onBack),
    );
  }

  void _showRoomSheet(BuildContext context, FullFurnishingController controller) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        child: Wrap(
          spacing: AppSpace.x2,
          runSpacing: AppSpace.x2,
          children: [
            for (final id in _pickable)
              AppChip(
                label: _titleOf(id),
                onTap: () {
                  controller.addRoom(id);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
