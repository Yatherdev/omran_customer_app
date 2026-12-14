// مش مستخدمة في الرحلة بعد التوحيد.
// SCREEN 7 — الاحتياجات والميزانية
// Everything here is optional. Skipped entirely for وحدة تليفزيون.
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
import 'order_steps.dart';
import '../../../widgets/app_level_card.dart';
import '../../../data/section_questions.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';

const _priorities = ['أعلى جودة', 'أفضل استغلال للمساحة', 'أنيق وعصري', 'أقل تكلفة', 'سهل التنظيف'];

const _budgets = [
  ('lowest', 'أقل تكلفة ممكنة'),
  ('medium', 'متوسطة'),
  ('higher', 'مستعد أدفع مقابل جودة أعلى'),
  ('undecided', 'لسه مش محدد'),
];

class NeedsScreen extends ConsumerStatefulWidget {
  const NeedsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends ConsumerState<NeedsScreen> {
  final Set<String> _needs = {};
  final Set<String> _picked = {};
  String _budget = 'undecided';
  String _sectionName = '';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final request = await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      final categories = request?['categories'] as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() {
        _sectionName = (categories?['name_ar'] as String?) ?? '';
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل الاحتياجات، جرّب تاني';
        });
      }
    }
  }

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).saveNeeds(
            widget.requestId,
            needs: _needs.toList(),
            priorities: _picked.toList(),
            budgetBand: _budget,
          );
      if (!mounted) return;
      final isFullFurnishing = _sectionName == 'فرش أثاث كامل';
      context.push('/request/${widget.requestId}/${isFullFurnishing ? 'sections' : 'notes'}');
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final needs = needsBySection[_sectionName] ?? const <String>[];
    return AppFlowScaffold(
      title: 'إيه المهم بالنسبالك',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(message: _error!, tone: AppBannerTone.danger, iconPaths: OmranIcons.alert),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (needs.isNotEmpty) ...[
                  const AppSectionLabel('احتياجات القسم'),
                  const SizedBox(height: AppSpace.x2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final n in needs)
                        AppChip(
                          label: n,
                          selected: _needs.contains(n),
                          onTap: () => setState(
                            () => _needs.contains(n) ? _needs.remove(n) : _needs.add(n),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x4),
                ],
                const AppSectionLabel('أولوياتك'),
                const SizedBox(height: AppSpace.x2),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in _priorities)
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
                for (final b in _budgets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
                    child: AppLevelCard(
                      title: b.$2,
                      caption: '',
                      selected: _budget == b.$1,
                      onTap: () => setState(() => _budget = b.$1),
                    ),
                  ),
                const SizedBox(height: AppSpace.x2),
                const AppBanner(
                  message: 'كل حقل هنا اختياري. مش هتوقفك عن الإرسال لو ما اخترتهوش.',
                  tone: AppBannerTone.info,
                  iconPaths: OmranIcons.info,
                ),
              ],
            ),
      primary: AppButton(
        label: 'كمّل للمراجعة',
        onPressed: _loading || _saving ? null : _next,
      ),
    );
  }
}
