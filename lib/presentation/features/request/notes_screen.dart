// «ملاحظاتك»، خطوة واحدة على الطلب كله، بعد الأولويات والميزانية.
//
// المواعيد اتشالت من الرحلة (قرار أحمد، هيعملها بعدين): مفيش يوم ولا
// شرائح ولا حجز ولا إلغاء، والطلب بيكمّل على المراجعة من غير أي شرط ميعاد.
// اللي فاضل: خانة كتابة بسيطة، حفظ، وتحذير لو العميل بيتخطّى كلام مش محفوظ.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_confirm_dialog.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import 'journey_steps.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _notes = TextEditingController();
  bool _saving = false;
  bool _loading = true;

  /// خطأ التحميل بيوقف الشاشة لحد ما يتحل: لو الخانة فاضية والعميل كتب
  /// وكمّل، كان ممكن يكتب فوق ملاحظات محفوظة من غير ما يشوفها.
  String? _loadError;

  /// خطأ الحفظ بيظهر تحت الخانة والعميل بيفضل في مكانه.
  String? _saveError;

  /// آخر نص محفوظ على الطلب، التخطّي بيسأل لو الخانة اتغيّرت عنه.
  String _saved = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// بيقرا الملاحظات المحفوظة، الرجوع للشاشة بيعرضها تاني.
  Future<void> _load() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final request = await ref
          .read(requestRepositoryProvider)
          .fetchRequest(widget.requestId);
      if (!mounted) return;
      final saved = (request?['notes'] as String?) ?? '';
      setState(() {
        _saved = saved;
        _notes.text = saved;
        _loading = false;
      });
    } catch (e) {
      logError('notes_screen._load', e);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'مش قادرين نحمّل ملاحظاتك، جرّب تاني';
      });
    }
  }

  bool get _dirty => _notes.text.trim() != _saved.trim();

  Future<void> _continue() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final text = _notes.text.trim();
      await ref.read(requestRepositoryProvider).updateFields(widget.requestId, {
        'notes': text.isEmpty ? null : text,
      });
      if (!mounted) return;
      context.replace('/request/${widget.requestId}/review');
    } catch (e) {
      logError('notes_screen._continue', e);
      if (mounted) setState(() => _saveError = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// التخطّي: لو في كلام في الخانة لسه ماحفظش، بنسأل قبل ما نسيبه.
  Future<void> _skip() async {
    if (_saving) return;
    if (_dirty) {
      final ok = await showAppConfirmDialog(
        context,
        title: 'في كلام لسه ماحفظتوش',
        message: 'ملاحظاتك هتتساب زي آخر حفظ. تكمل من غيرها؟',
        confirmLabel: 'كمّل من غير حفظ',
      );
      if (ok != true || !mounted) return;
    }
    context.replace('/request/${widget.requestId}/review');
  }

  @override
  Widget build(BuildContext context) {
    final plan = journeyPlanOf(ref, widget.requestId);
    return AppFlowScaffold(
      title: 'ملاحظاتك',
      steps: plan.bar,
      step: plan.stepOf(JourneyPlan.notesKey),
      onBack: () => context.pop(),
      banner: _loadError == null
          ? null
          : AppBanner(
              message: _loadError!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: _load,
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'ملاحظاتك',
            message: 'اكتب اللي في دماغك بكلامك.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('ملاحظاتك', style: AppType.of(context).bodyStrong),
                    ),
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
          if (_saveError != null) ...[
            const SizedBox(height: AppSpace.x2),
            Text(
              _saveError!,
              style: AppType.of(context).caption.copyWith(color: AppColors.danger),
            ),
          ],
        ],
      ),
      primary: AppButton(
        label: 'كمّل للمراجعة',
        onPressed: _saving || _loading || _loadError != null ? null : _continue,
      ),
      secondary: AppButtonSecondary(
        label: 'تخطّى الملاحظات',
        onPressed: _saving || _loading || _loadError != null ? null : _skip,
      ),
    );
  }
}
