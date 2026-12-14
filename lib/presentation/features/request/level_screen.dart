// مش مستخدمة في الرحلة بعد التوحيد.
// SCREEN 6 — مستوى الخامات
// One level, no factories, no colors, no prices.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';

class LevelScreen extends ConsumerStatefulWidget {
  const LevelScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends ConsumerState<LevelScreen> {
  static const _levels = [
    ('economy', 'اقتصادي', 'خامات عملية، وأقل تكلفة'),
    ('balanced', 'متوازن', 'خامات كويسة بسعر معقول'),
    ('premium', 'فاخر', 'أعلى جودة في الخامات والتشطيب'),
    ('recommend', 'رشّح لي الأنسب', 'سيبها للخبير يختار على حسب طلبك'),
  ];

  String _level = 'balanced';
  bool _saving = false;
  String? _error;

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).saveLevel(widget.requestId, _level);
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
      title: 'الخامات',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(message: _error!, tone: AppBannerTone.danger, iconPaths: OmranIcons.alert),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHero(
            title: 'اختار مستوى الخامات',
            message: 'مش محتاج تعرف مصانع ولا أسعار ألواح. اختار المستوى، وإحنا نوصّله للمصنع المناسب.',
          ),
          const SizedBox(height: AppSpace.x4),
          for (final l in _levels)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
              child: AppLevelCard(
                title: l.$2,
                caption: l.$3,
                badge: l.$1 == 'balanced' ? 'الأكثر طلباً' : null,
                selected: _level == l.$1,
                onTap: () => setState(() => _level = l.$1),
              ),
            ),
        ],
      ),
      primary: AppButton(label: 'كمّل', onPressed: _saving ? null : _next),
    );
  }
}
