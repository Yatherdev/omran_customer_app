// مش مستخدمة في الرحلة بعد التوحيد.
// Sections review — one row per asked item (section or room) with its own
// state; «تعديل» reopens that item's questions and returns here.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/models/full_furnishing.dart';
import '../../../../state/full_furnishing_controller.dart';
import '../../../../theme/app_tokens.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_chip.dart';
import '../../../../widgets/app_flow_scaffold.dart';
import '../../../../widgets/app_hero.dart';
import '../../../../widgets/app_section_label.dart';
import '../order_steps.dart';

class SectionsReviewScreen extends ConsumerWidget {
  const SectionsReviewScreen({
    super.key,
    required this.requestId,
    required this.onEdit,
    required this.onContinue,
    this.onBack,
  });

  final String requestId;
  final ValueChanged<String> onEdit;
  final VoidCallback onContinue;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(fullFurnishingProvider);

    return AppFlowScaffold(
      title: 'راجع طلبك',
      steps: OrderSteps.single, step: 4,
      onBack: onBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'راجع طلبك',
            message: 'كل حاجة طلبتها في سطر، وحالتها جنبها. «تعديل» بيرجّعك لأسئلتها هي بس.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppSectionLabel(
            'اللي طلبته',
            trailing: AppCounterChip(
              current: ref.read(fullFurnishingProvider.notifier).doneCount,
              max: draft.rooms.length,
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          for (final room in draft.rooms) ...[
            AppCard(
              onTap: () => onEdit(room.id),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(room.displayName, style: AppType.bodyStrong),
                        const SizedBox(height: AppSpace.x1),
                        Text(
                          room.done ? 'كل الأسئلة اتجاوبت' : 'لسه فيه أسئلة',
                          style: AppType.tiny.copyWith(
                            color: room.done ? AppColors.ink2 : AppColors.warm,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppPill(
                    label: room.done ? 'مكتمل' : 'ناقص',
                    tone: room.done ? AppPillTone.good : AppPillTone.warn,
                  ),
                  const SizedBox(width: AppSpace.x2),
                  const Text('تعديل', style: AppType.summaryEdit),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
        ],
      ),
      primary: AppButton(
        label: 'كمّل للطلب',
        onPressed: draft.allRoomsDone ? onContinue : null,
      ),
      secondary: AppButtonSecondary(label: 'رجوع', onPressed: onBack),
    );
  }
}
