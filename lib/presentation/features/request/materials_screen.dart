// مش مستخدمة في الرحلة بعد التوحيد.
// Style chips + materials level cards on one screen: same decision, asked once.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import 'order_steps.dart';

const _styles = <String>['مودرن', 'كلاسيك', 'مش متأكد'];

/// Display title → requests.level enum value.
const _levelIds = <String, String>{
  'اقتصادي': 'economy',
  'متوازن': 'balanced',
  'فاخر': 'premium',
};

const _levels = <({String title, String caption})>[
  (title: 'اقتصادي', caption: 'خفيف واقتصادي، مناسب لو الأوضة مش الاستخدام اليومي.'),
  (title: 'متوازن', caption: 'أثقل شوية وإحساس أحسن، وده اللي معظم الناس بتختاره.'),
  (title: 'فاخر', caption: 'أثقل إحساس وأفضل خامة، وبيبان في الفرشة والدهان.'),
];

class MaterialsScreen extends ConsumerStatefulWidget {
  const MaterialsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends ConsumerState<MaterialsScreen> {
  String? _style;
  String? _level;
  bool _saving = false;
  String? _error;

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      final repo = ref.read(requestRepositoryProvider);
      await repo.updateFields(widget.requestId, {
        if (_style != null) 'style': _style,
        if (_level != null) 'level': _levelIds[_level],
      });
      if (!mounted) return;
      final hasDoors = await _hasDoors();
      if (!mounted) return;
      context.push('/request/${widget.requestId}/${hasDoors ? 'door-swing' : 'needs'}');
    } catch (_) {
      if (mounted) setState(() => _error = 'الاختيار ماحفظش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _hasDoors() async {
    final request = await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
    final categories = request?['categories'] as Map<String, dynamic>?;
    return sectionsWithDoorsTitles.contains(categories?['name_ar']);
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'الطراز ومستوى الخامات',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'الطراز ومستوى الخامات',
            message: 'الطراز فوق، والمستوى تحت. الاتنين قرار واحد عن الشكل.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          Row(
            children: [
              for (final style in _styles) ...[
                AppChip(
                  label: style,
                  selected: _style == style,
                  onTap: () => setState(() => _style = style),
                ),
                const SizedBox(width: AppSpace.x2),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.blockGap),
          const AppSectionLabel('مستوى الخامات'),
          const SizedBox(height: AppSpace.x2),
          for (final level in _levels) ...[
            AppLevelCard(
              title: level.title,
              caption: level.caption,
              selected: _level == level.title,
              onTap: () => setState(() => _level = level.title),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
          if (_error != null)
            Text(_error!, style: AppType.caption.copyWith(color: AppColors.danger)),
        ],
      ),
      primary: AppButton(
        label: 'كمّل لإيه المهم',
        onPressed: _saving ? null : _next,
      ),
    );
  }
}

const sectionsWithDoorsTitles = {'دريسنج', 'وحدة تليفزيون'};
