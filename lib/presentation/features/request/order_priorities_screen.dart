// مش مستخدمة في الرحلة بعد التوحيد.
// SCREEN 4: أولوياتك وميزانيتك، مرة واحدة للطلب كله
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import 'order_steps.dart';
import 'section_content.dart';

class OrderPrioritiesScreen extends ConsumerStatefulWidget {
  const OrderPrioritiesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<OrderPrioritiesScreen> createState() =>
      _OrderPrioritiesScreenState();
}

class _OrderPrioritiesScreenState extends ConsumerState<OrderPrioritiesScreen> {
  final Set<String> _picked = {};
  String _budget = 'undecided';
  bool _saving = false;
  String? _error;

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).updateFields(
        widget.requestId,
        {
          'priorities': _picked.toList(),
          'budget_band': _budget,
        },
      );
      if (!mounted) return;
      context.push('/request/${widget.requestId}/review');
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'أولوياتك',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHero(
            title: 'إيه المهم بالنسبالك',
            message: 'السؤال ده على الطلب كله، مش على أوضة واحدة. اختار اللي يهمك وكمّل.',
          ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('أولوياتك'),
          const SizedBox(height: AppSpace.x2),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in kPriorities)
                AppChip(
                  label: p,
                  selected: _picked.contains(p),
                  onTap: () => setState(
                    () => _picked.contains(p) ? _picked.remove(p) : _picked.add(p),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('ميزانية المشروع تقريباً'),
          const SizedBox(height: AppSpace.x2),
          for (final b in kBudgets)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
              child: AppLevelCard(
                title: b.label,
                caption: '',
                selected: _budget == b.key,
                onTap: () => setState(() => _budget = b.key),
              ),
            ),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمكان',
        onPressed: _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => context.pop(),
      ),
    );
  }
}
