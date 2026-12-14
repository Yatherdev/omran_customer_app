// مش مستخدمة في الرحلة بعد التوحيد.
// Door swing — agreed addition, asked only for sections that have doors
// (دريسنج and وحدة تليفزيون). Saves requests.door_swing.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../data/section_questions.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import 'order_steps.dart';

class DoorSwingScreen extends ConsumerStatefulWidget {
  const DoorSwingScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<DoorSwingScreen> createState() => _DoorSwingScreenState();
}

class _DoorSwingScreenState extends ConsumerState<DoorSwingScreen> {
  String? _selectedId;
  bool _saving = false;
  String? _error;

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).updateFields(
            widget.requestId,
            {'door_swing': _selectedId},
          );
      if (!mounted) return;
      context.push('/request/${widget.requestId}/needs');
    } catch (_) {
      if (mounted) setState(() => _error = 'الاختيار ماحفظش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'فتح الأبواب',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'الأبواب بتفتح إزاي؟',
            message: 'السؤال ده بيغيّر المقاس، عشان كده جاي قبل المراجعة وقبل ما نطلب سعر.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          for (final option in doorSwingOptions) ...[
            AppLevelCard(
              title: option.label,
              caption: option.caption,
              selected: _selectedId == option.id,
              onTap: () => setState(() => _selectedId = option.id),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
          if (_error != null)
            Text(_error!, style: AppType.caption.copyWith(color: AppColors.danger)),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمراجعة',
        onPressed: _selectedId == null || _saving ? null : _next,
      ),
    );
  }
}
