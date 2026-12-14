// مش مستخدمة في الرحلة بعد التوحيد.
// القسم — nine cards driven by omranSections only. Order, titles, captions
// and icons all come from that list; this file never composes them.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../data/section_questions.dart';
import '../../../state/full_furnishing_controller.dart';
import '../../../theme/app_sections.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import 'order_steps.dart';

final _categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _selectedId;
  bool _saving = false;
  String? _error;

  OmranSection? get _selected {
    for (final s in omranSections) {
      if (s.id == _selectedId) return s;
    }
    return null;
  }

  Future<void> _next() async {
    final section = _selected;
    if (section == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final categories = await ref.read(_categoriesProvider.future);
      final nameAr = sectionCategoryName[section.id]!;
      final category = categories.where((c) => c.nameAr == nameAr).firstOrNull;
      if (category == null) throw StateError('unknown section $nameAr');
      final repo = ref.read(requestRepositoryProvider);
      await repo.saveSection(widget.requestId, category.id);
      final controller = ref.read(fullFurnishingProvider.notifier);
      if (section.id != 'full_furnishing' && section.id != 'other') {
        controller.addSection(section.id);
      }
      if (!mounted) return;
      switch (section.id) {
        case 'full_furnishing':
          context.push('/request/${widget.requestId}/full/rooms');
        case 'other':
          context.push('/request/${widget.requestId}/notes');
        default:
          context.push('/request/${widget.requestId}/place');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نحفظ القسم، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'القسم',
      steps: OrderSteps.single, step: 1,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'اختار القسم',
            message: 'القسم هو اللي بيحدد الأسئلة والمقاسات اللي هتظهر بعد كده — عشان مايتسألش عن حاجة مالهاش لازمة في النوع ده.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppSectionGrid(
            children: [
              for (final section in omranSections.where((s) => s.showInGrid))
                AppSectionCard(
                  title: section.title,
                  caption: section.cardCaption,
                  icon: section.icon,
                  selected: section.id == _selectedId,
                  onTap: () => setState(() => _selectedId = section.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.blockGap),
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمكان',
        onPressed: _selected == null || _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(label: 'رجوع للصور والملاحظات', onPressed: () => context.pop()),
    );
  }
}
