// الأولويات والميزانية — خطوة واحدة على مستوى الطلب كله، بتتسأل مرة واحدة.
// شرائح الميزانية الجاهزة + «اكتب مبلغك بالظبط» + الأولويات (أكتر من واحدة).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/nav_guard.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import '../../../data/catalog_repository.dart';
import 'journey_controller.dart';
import 'journey_steps.dart';
import 'section_content.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

class OrderBudgetScreen extends ConsumerStatefulWidget {
  const OrderBudgetScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<OrderBudgetScreen> createState() =>
      _OrderBudgetScreenState();
}

class _OrderBudgetScreenState extends ConsumerState<OrderBudgetScreen> {
  // الحقول للعرض بس. الأولويات والميزانية في الكنترولر.
  final TextEditingController _min = TextEditingController();
  final TextEditingController _max = TextEditingController();
  bool _loading = true;
  String? _error;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  Set<String> get _priorities => _journey.project.priorities.toSet();
  String get _budget => _journey.project.budgetBand;
  bool get _saving => _journey.save == JourneySave.saving;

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
    await _ctl.load();
    if (!mounted) return;
    final project = _journey.project;
    setState(() {
      final min = project.budgetMin;
      final max = project.budgetMax;
      if (min != null) _min.text = '$min';
      if (max != null) _max.text = '$max';
      _loading = false;
    });
  }

  Future<void> _next() async {
    // الأولويات والميزانية بيتكتبوا في الكنترولر، وهو اللي بيحفظ.
    _ctl.setPriorities(_priorities.toList());
    _ctl.setBudget(
      band: _budget,
      min: _amount(_min),
      max: _amount(_max),
    );
    // الحفظ في الخلفية والانتقال فوري.
    unawaited(_ctl.flush());
    // المراجعة بتتجهّز (روابط الصور والكتالوج) والشريط شغال، وبعدها بننتقل.
    await _ctl.prepareStep(() async {
      await _ctl.warmPhotos(_journey.photos);
      try {
        await ref.read(categoriesProvider.future);
      } catch (_) {
        // الكتالوج مش شرط للمراجعة: لو فشل بنكمّل والمراجعة بتقراه بنفسها.
      }
    });
    if (!mounted) return;
    // الخطوة اللي بعد الميزانية في الخطة هي المراجعة.
    pushOnce(context, '/request/${widget.requestId}/review');
  }

  /// الرجوع: بنحفظ الأول، ولو الحفظ فشل بنفضل مكاننا.
  Future<void> _back() async {
    _ctl.setPriorities(_priorities.toList());
    _ctl.setBudget(
      band: _budget,
      min: _amount(_min),
      max: _amount(_max),
    );
    unawaited(_ctl.flush());
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // اشتراك في الكنترولر: أي تغيير في الطلب بيرسم الشاشة تاني.
    // الاشتراك في اللي الشاشة بترسمه بس: تغيّر «بيتحفظ/اتحفظ» في الهيدر
    // مش بيعيد بناء الشاشة كلها مع كل دوسة.
    ref.watch(journeyControllerProvider(widget.requestId).select((s) => (s.project, s.save == JourneySave.saving)));

    final plan = journeyPlan;
    return AppFlowScaffold(
      title: 'الأولويات والميزانية',
      // العدد من الخطة الواحدة؛ ولو الطلب لسه بيتقري مفيش شريط مخمّن.
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.budgetKey),
      onBack: _back,
      busy: _loading,
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
            ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : Column(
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
                  final next = _priorities;
                  if (!next.remove(p)) next.add(p);
                  _ctl.setPriorities(next.toList());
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
                onTap: () => setState(() {
                  _ctl.setBudget(
                    band: b.key,
                    min: _amount(_min),
                    max: _amount(_max),
                  );
                }),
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
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink3),
          ),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمراجعة',
        onPressed: _saving || _loading ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => context.pop(),
      ),
    );
  }
}
