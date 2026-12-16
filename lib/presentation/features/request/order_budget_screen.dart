// الأولويات والميزانية — خطوة واحدة على مستوى الطلب كله، بتتسأل مرة واحدة.
// شرائح الميزانية الجاهزة + «اكتب مبلغك بالظبط» + الأولويات (أكتر من واحدة).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import 'journey_steps.dart';
import 'section_content.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

class OrderBudgetScreen extends ConsumerStatefulWidget {
  const OrderBudgetScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<OrderBudgetScreen> createState() =>
      _OrderBudgetScreenState();
}

class _OrderBudgetScreenState extends ConsumerState<OrderBudgetScreen> {
  final TextEditingController _min = TextEditingController();
  final TextEditingController _max = TextEditingController();
  final Set<String> _priorities = <String>{};
  String _budget = 'undecided';
  bool _saving = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  /// الأرقام بتيجي عربي من الكيبورد، وبنحولها قبل الحفظ.
  String _latin(String text) => text.trim().replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
      );

  int? _amount(TextEditingController c) => int.tryParse(_latin(c.text));

  /// الرجوع للشاشة بيعرض اللي اتحفظ — مش شاشة فاضية من أول وجديد.
  Future<void> _load() async {
    try {
      final request =
          await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      if (!mounted) return;
      setState(() {
        final saved = request?['priorities'];
        if (saved is List) {
          _priorities
            ..clear()
            ..addAll(saved.whereType<String>());
        }
        final band = request?['budget_band'];
        if (band is String && band.isNotEmpty) _budget = band;
        final min = request?['budget_min'];
        if (min is num) _min.text = '${min.toInt()}';
        final max = request?['budget_max'];
        if (max is num) _max.text = '${max.toInt()}';
        _loading = false;
      });
    } catch (e) {
      logError('order_budget_screen._load', e);
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _next() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(requestRepositoryProvider).savePrioritiesAndBudget(
            widget.requestId,
            priorities: _priorities.toList(),
            budgetBand: _budget,
            budgetMin: _amount(_min),
            budgetMax: _amount(_max),
          );
      if (!mounted) return;
      // الخطوة اللي بعد الميزانية في الخطة دايمًا «ملاحظاتك وموعدك»،
      // وبعدها المراجعة.
      context.push('/request/${widget.requestId}/notes');
    } catch (e) {
      logError('order_budget_screen._next', e);
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = journeyPlanOf(ref, widget.requestId);
    return AppFlowScaffold(
      title: 'الأولويات والميزانية',
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.budgetKey),
      onBack: () => context.pop(),
      busy: _saving || _loading,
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
            title: 'الأولويات والميزانية',
            message:
                'قولنا إيه الأهم بالنسبالك، والمبلغ اللي في دماغك. كله اختياري — اللي مش عارفه سيبه فاضي.',
          ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('إيه الأهم بالنسبالك؟'),
          const SizedBox(height: AppSpace.x2),
          for (final p in kPriorities)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.blockGap),
              child: AppLevelCard(
                title: p,
                caption: '',
                selected: _priorities.contains(p),
                onTap: () => setState(() {
                  if (!_priorities.remove(p)) _priorities.add(p);
                }),
              ),
            ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('الميزانية التقريبية'),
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
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('أو اكتب مبلغك بالظبط'),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _min,
                  hint: 'من',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpace.blockGap),
              Expanded(
                child: AppTextField(
                  controller: _max,
                  hint: 'إلى',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          Text(
            'اتركهم فاضيين لو مش عارف — مش شرط.',
            style: AppType.of(context).tiny.copyWith(color: AppColors.ink3),
          ),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للملاحظات',
        onPressed: _saving || _loading ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => context.pop(),
      ),
    );
  }
}
