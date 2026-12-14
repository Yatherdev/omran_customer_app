// مش مستخدمة في الرحلة بعد التوحيد.
// المقاسات — prefilled as estimated. Field set comes from the chosen section;
// every row can be cleared and its source changed.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../data/section_questions.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import 'order_steps.dart';

class DetailsScreen extends ConsumerStatefulWidget {
  const DetailsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends ConsumerState<DetailsScreen> {
  String _sectionId = 'kitchen';
  bool _loading = true;
  bool _saving = false;
  String? _error;
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FieldSource> _sources = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<DimensionField> get _fields => dimensionsFor(_sectionId);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(requestRepositoryProvider);
      final request = await repo.fetchRequest(widget.requestId);
      final categories = request?['categories'] as Map<String, dynamic>?;
      final name = (categories?['name_ar'] as String?) ?? '';
      final sectionId = sectionCategoryName.entries
          .firstWhere((e) => e.value == name, orElse: () => const MapEntry('kitchen', ''))
          .key;
      final saved = await repo.fetchFieldValues(widget.requestId);
      if (!mounted) return;
      setState(() {
        _sectionId = sectionId;
        _loading = false;
        for (final row in saved) {
          final key = row['field_key'] as String? ?? '';
          final label = row['label_ar'] as String? ?? key;
          final v = row['value_cm'];
          if (v != null) {
            _controller(label).text = '$v';
          }
          final src = row['source'] as String?;
          if (src != null) {
            _sources[label] = FieldSource.values.firstWhere(
              (e) => e.name == src,
              orElse: () => FieldSource.estimated,
            );
          }
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل المقاسات، جرّب تاني';
        });
      }
    }
  }

  TextEditingController _controller(String label) => _controllers.putIfAbsent(
        label,
        () => TextEditingController(
          text: _fields.firstWhere((f) => f.label == label, orElse: () => _fields.first).initial,
        ),
      );

  FieldSource _source(String label) => _sources[label] ?? FieldSource.estimated;

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      final values = <FieldValue>[
        for (var i = 0; i < _fields.length; i++)
          () {
            final f = _fields[i];
            final text = _controller(f.label).text.trim();
            final latin = text.replaceAllMapped(
              RegExp(r'[٠-٩]'),
              (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
            );
            return FieldValue(
              fieldKey: f.key ?? f.label,
              labelAr: f.label,
              valueCm: text.isEmpty ? null : num.tryParse(latin)?.toDouble(),
              source: _source(f.label).name,
              sort: i,
            );
          }(),
      ];
      await ref.read(requestRepositoryProvider).saveFieldValues(widget.requestId, values);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/materials');
    } catch (_) {
      if (mounted) setState(() => _error = 'المقاسات ماحفظتش، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'المقاسات',
      steps: OrderSteps.single, step: 3,
      onBack: () => context.pop(),
      busy: _saving,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppHero(
                  title: 'المقاسات',
                  message: 'حابب تعدّل رقم؟ اضغط عليه. ولو مش عارف، سيبه والخبير بيقيس.',
                ),
                const SizedBox(height: AppSpace.blockGap),
                AppCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < _fields.length; i++) ...[
                        if (i > 0) const AppDivider(),
                        AppMeasurementRow(
                          label: _fields[i].label,
                          hint: 'سم',
                          controller: _controller(_fields[i].label),
                          source: _source(_fields[i].label),
                          optional: _fields[i].optional,
                          onSourceChanged: (s) =>
                              setState(() => _sources[_fields[i].label] = s),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.blockGap),
                const AppBanner(
                  message: 'الأرقام دي تقدير من عندنا، مش مقاس على أرضك. عدّلها أو سيبها، والخبير بيأكد في الزيارة.',
                  tone: AppBannerTone.info,
                  iconPaths: OmranIcons.info,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.x2),
                    child: Text(_error!, style: AppType.caption.copyWith(color: AppColors.danger)),
                  ),
              ],
            ),
      primary: AppButton(
        label: 'كمّل للطراز',
        onPressed: _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(label: 'عمران يقيس في الزيارة', onPressed: () {}),
    );
  }
}
