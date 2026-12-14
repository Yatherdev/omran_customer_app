// Notes + appointment on one screen: free-text notes on top, the visit slot
// underneath. «زيارة قياس» is the only appointment type; «اليوم»/«الساعة» stay
// «—» until a slot is actually chosen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../state/full_furnishing_controller.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import 'order_steps.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _notes = TextEditingController();
  bool _nearestSlot = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    setState(() => _saving = true);
    try {
      final text = _notes.text.trim();
      await ref.read(requestRepositoryProvider).updateFields(widget.requestId, {
        'notes': text.isEmpty ? null : text,
      });
      ref.read(fullFurnishingProvider.notifier).setNotes(text);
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
      title: 'ملاحظاتك وموعدك',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'ملاحظاتك وموعدك',
            message: 'اكتب اللي في دماغك بكلامك، واختار ميعاد الزيارة. الاتنين في صفحة واحدة.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('ملاحظاتك', style: AppType.bodyStrong)),
                    const AppPill(label: 'اختياري'),
                  ],
                ),
                const SizedBox(height: AppSpace.x2),
                AppTextField(
                  controller: _notes,
                  hint: 'اكتب هنا…',
                  maxLines: 4,
                  maxLength: 500,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.blockGap),
          const AppSectionLabel('الموعد'),
          const SizedBox(height: AppSpace.x2),
          AppCard(
            child: Column(
              children: [
                const AppKeyValueRow(label: 'نوع الموعد', value: 'زيارة قياس'),
                const AppDivider(),
                const AppKeyValueRow(label: 'اليوم', value: '—'),
                const AppDivider(),
                const AppKeyValueRow(label: 'الساعة', value: '—'),
                const SizedBox(height: AppSpace.x2),
                Row(
                  children: [
                    AppChip(
                      label: 'أقرب ميعاد متاح',
                      selected: _nearestSlot,
                      onTap: () => setState(() => _nearestSlot = true),
                    ),
                    const SizedBox(width: AppSpace.x2),
                    AppChip(
                      label: 'اختار يوم تاني',
                      selected: !_nearestSlot,
                      onTap: () => setState(() => _nearestSlot = false),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.x2),
            Text(_error!, style: AppType.caption.copyWith(color: AppColors.danger)),
          ],
        ],
      ),
      primary: AppButton(
        label: 'كمّل للقسم',
        onPressed: _saving ? null : _continue,
      ),
      secondary: AppButtonSecondary(
        label: 'تخطّى الملاحظات',
        onPressed: _saving ? null : () => context.push('/request/${widget.requestId}/review'),
      ),
    );
  }
}
