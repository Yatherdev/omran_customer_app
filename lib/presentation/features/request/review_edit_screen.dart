// SCREEN 9 — تعديل صف واحد
// One row of the review, opened on its own, saving straight back.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_toast.dart';
import '../../../core/error_log.dart';

class ReviewEditScreen extends ConsumerStatefulWidget {
  const ReviewEditScreen({
    super.key,
    required this.requestId,
    required this.fieldKey,
    required this.label,
    required this.value,
  });

  final String requestId;
  final String fieldKey;
  final String label;
  final String value;

  @override
  ConsumerState<ReviewEditScreen> createState() => _ReviewEditScreenState();
}

class _ReviewEditScreenState extends ConsumerState<ReviewEditScreen> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final repo = ref.read(requestRepositoryProvider);
      final rows = await repo.fetchFieldValues(widget.requestId);
      final existing = rows.where((r) => r['field_key'] == widget.fieldKey).firstOrNull;
      final text = _controller.text.trim();
      final latin = text.replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
      );
      await repo.saveFieldValues(widget.requestId, [
        FieldValue(
          fieldKey: widget.fieldKey,
          labelAr: widget.label,
          valueCm: text.isEmpty ? null : num.tryParse(latin)?.toDouble(),
          source: (existing?['source'] as String?) ?? 'measured',
          sort: (existing?['sort'] as int?) ?? 0,
        ),
      ]);
      if (!mounted) return;
      showAppToast(context, 'اتحفظ');
      context.pop();
    } catch (e) {
      logError('review_edit_screen._save', e);
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'تعديل',
      steps: OrderSteps.single, step: 4,
      onBack: () => context.pop(),
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(message: _error!, tone: AppBannerTone.danger, iconPaths: OmranIcons.alert),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHero(title: widget.label, message: 'عدّل القيمة وارجع للمراجعة. باقي الطلب زي ما هو.'),
          const SizedBox(height: AppSpace.x4),
          AppSectionLabel(widget.label),
          const SizedBox(height: AppSpace.x2),
          AppTextField(controller: _controller, hint: 'اكتب القيمة'),
        ],
      ),
      primary: AppButton(label: 'حفظ', onPressed: _saving ? null : _save),
      secondary: AppButtonSecondary(label: 'إلغاء', onPressed: () => context.pop()),
    );
  }
}
