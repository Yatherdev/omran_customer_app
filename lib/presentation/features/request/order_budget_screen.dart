// SCREEN: ميزانية المشروع — خاصة بفلو «فرش أثاث كامل».
// شرائح الميزانية الجاهزة + اختيار «اكتب مبلغك بالظبط» بحقلين من/إلى.
// شاشة «أولوياتك» و«مكان التنفيذ» مش بيستخدموا في الرحلة دي.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import 'full_furnishing_journey.dart';
import 'order_steps.dart';
import 'section_content.dart';
import '../../../core/error_log.dart';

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
  String _budget = 'undecided';
  bool _saving = false;
  String? _error;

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

  int? _amount(TextEditingController c) =>
      int.tryParse(_latin(c.text));

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).updateFields(
        widget.requestId,
        {
          'budget_band': _budget,
          'budget_min': _amount(_min),
          'budget_max': _amount(_max),
        },
      );
      if (!mounted) return;
      context.push('/request/${widget.requestId}/review');
    } catch (e) {
      logError('order_budget_screen._next', e);
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // الشريط بيقف على آخر خطوة في الوضعين — التمانية في الأوضة الواحدة
    // والخمس في الفرش الكامل.
    final single = ref.watch(fullFurnishingProvider).mode ==
        OrderJourneyMode.single;
    final steps = single ? OrderSteps.singleRoom : OrderSteps.room;
    return AppFlowScaffold(
      title: 'ميزانية المشروع',
      steps: steps,
      step: steps.total,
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
            title: 'ميزانية المشروع',
            message:
                'اختار التقريبية اللي في دماغك، أو اكتب المبلغ اللي ناوي تصرفه بالظبط. الاتنين اختياريين.',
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
            style: AppType.tiny.copyWith(color: AppColors.ink3),
          ),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمراجعة',
        onPressed: _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => context.pop(),
      ),
    );
  }
}
