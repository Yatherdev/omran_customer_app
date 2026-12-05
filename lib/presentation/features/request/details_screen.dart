import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';

/// C5 Light details [p21]: optional size mode, measurements, budget,
/// floor/elevator, notes. Everything is optional per spec.
class DetailsScreen extends ConsumerStatefulWidget {
  const DetailsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends ConsumerState<DetailsScreen> {
  String _sizeMode = 'approx'; // approx | exact
  final _width = TextEditingController();
  final _depth = TextEditingController();
  final _height = TextEditingController();
  final _budgetMin = TextEditingController();
  final _budgetMax = TextEditingController();
  final _floor = TextEditingController();
  final _notes = TextEditingController();
  bool _hasElevator = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _width, _depth, _height, _budgetMin, _budgetMax, _floor, _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', ''));

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(requestRepositoryProvider).saveDetails(
            widget.requestId,
            sizeMode: _sizeMode,
            widthCm: _num(_width),
            depthCm: _num(_depth),
            heightCm: _num(_height),
            budgetMin: _num(_budgetMin),
            budgetMax: _num(_budgetMax),
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          );
      // floor/has_elevator are columns too; save via update if set.
      await ref.read(requestRepositoryProvider).updateFields(widget.requestId, {
        'floor': int.tryParse(_floor.text.trim()),
        'has_elevator': _hasElevator,
      });
      if (mounted) {
        context.pushReplacement('/request/${widget.requestId}/summary');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text('المقاسات', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'approx', label: Text('تقريبية')),
              ButtonSegment(value: 'exact', label: Text('دقيقة')),
            ],
            selected: {_sizeMode},
            onSelectionChanged: (s) => setState(() => _sizeMode = s.first),
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _width,
                  label: 'العرض (سم)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: AppTextField(
                  controller: _depth,
                  label: 'العمق (سم)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: AppTextField(
                  controller: _height,
                  label: 'الارتفاع (سم)',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Text('الميزانية', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _budgetMin,
                  label: 'من (ج.م)',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: AppTextField(
                  controller: _budgetMax,
                  label: 'إلى (ج.م)',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Text('الموقع والتركيب', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              SizedBox(
                width: 120,
                child: AppTextField(
                  controller: _floor,
                  label: 'الدور',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('يوجد مصعد', style: AppText.bodyMedium),
                  value: _hasElevator,
                  activeThumbColor: AppColors.buttonBrown,
                  onChanged: (v) => setState(() => _hasElevator = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          AppTextField(
            controller: _notes,
            label: 'ملاحظات',
            hint: 'أي تفاصيل تانية تهمّك',
            maxLines: 3,
          ),
          const SizedBox(height: AppSpacing.x6),
          AppButton(
            label: 'التالي: المراجعة',
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
