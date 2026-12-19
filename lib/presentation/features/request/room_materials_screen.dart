// خامات الأوضة واللون (خطوة ٥)
// العميل بيختار مصنع الألواح وبعدها اللون، ويقدر يطلب عينة من الخامة.
// الاختيار بيتحفظ في request_material_choices على صف الأوضة نفسه، فالستاف
// بيشوفه من هناك.
//
// الخطوة اختيارية: مفيش اختيار بيمنع العميل يكمل. ولو الكتالوج فاضي (مفيش
// مصنع مفعّل عليه ألوان) الخطوة بتتخطى بهدوء للمقاسات — مفيش شاشة فاضية.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/kit/app_icons.dart';
import '../../../core/formatters.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_flow_body.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_skeleton.dart';
import 'full_furnishing_journey.dart';
import 'journey_controller.dart';
import '../../../core/theme/theme.dart';

class RoomMaterialsScreen extends ConsumerStatefulWidget {
  const RoomMaterialsScreen({
    super.key,
    required this.requestId,
    required this.index,
  });

  final String requestId;
  final int index;

  @override
  ConsumerState<RoomMaterialsScreen> createState() =>
      _RoomMaterialsScreenState();
}

class _RoomMaterialsScreenState extends ConsumerState<RoomMaterialsScreen> {
  List<MaterialManufacturer> _makers = const <MaterialManufacturer>[];
  String? _makerId;
  String? _colorId;
  bool _sample = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  VoidCallback? _retry;

  JourneyState get _journey =>
      ref.read(journeyControllerProvider(widget.requestId));
  JourneyController get _ctl =>
      ref.read(journeyControllerProvider(widget.requestId).notifier);
  RoomDraft get _room => _journey.room(widget.index);

  String get _roomName =>
      _room.nameAr.trim().isEmpty ? 'الأوضة' : _room.nameAr.trim();

  MaterialManufacturer? get _maker {
    for (final m in _makers) {
      if (m.id == _makerId) return m;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    await _ctl.load();
    // الحفظ الأول: اختيار الخامة بيتربط بصف الأوضة، والصف بيتبني مع حفظ
    // الرحلة. لو الحفظ فشل، الشاشة بتكمل وبتقول للعميل إن الحفظ مش شغال.
    await _ctl.flush();
    if (!mounted) return;
    try {
      final repo = ref.read(requestRepositoryProvider);
      final catalog = await repo.fetchMaterialCatalog();
      if (!mounted) return;
      // مفيش خامات متاحة: الخطوة مالهاش معنى دلوقتي — بنعديها بهدوء.
      if (catalog.isEmpty) {
        context.pushReplacement(
          '/request/${widget.requestId}/room/${widget.index}/size',
        );
        return;
      }
      final saved = await repo.fetchMaterialChoice(
        widget.requestId,
        widget.index,
      );
      if (!mounted) return;
      setState(() {
        _makers = catalog;
        _makerId = _makerOf(saved, catalog);
        _colorId = saved?.colorId;
        _sample = saved?.sampleRequested ?? false;
        _loading = false;
        _error = null;
        _retry = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'مش قادرين نقرا الخامات، جرّب تاني';
        _retry = _read;
      });
    }
  }

  /// المصنع المختار: اللي اتحفظ، أو أول مصنع في الكتالوج.
  String _makerOf(MaterialChoice? saved, List<MaterialManufacturer> catalog) {
    final id = saved?.manufacturerId;
    for (final m in catalog) {
      if (m.id == id) return m.id;
    }
    return catalog.first.id;
  }

  /// اختيار المصنع بيفتح ألوانه. اللون اللي كان مختار من مصنع تاني مبقاش
  /// صالح، فبيتشال من الشاشة — الصف المحفوظ ما بيتغيّرش غير بلون جديد.
  void _pickMaker(MaterialManufacturer maker) {
    if (maker.id == _makerId) return;
    setState(() {
      _makerId = maker.id;
      _colorId = null;
      _sample = false;
    });
  }

  void _pickColor(String colorId) {
    setState(() {
      _colorId = colorId;
      _error = null;
      _retry = null;
    });
    _save();
  }

  void _toggleSample(bool value) {
    setState(() {
      _sample = value;
      _error = null;
      _retry = null;
    });
    _save();
  }

  /// الحفظ: صف واحد للأوضة، بيتحدّث لو موجود.
  Future<void> _save() async {
    final makerId = _makerId;
    final colorId = _colorId;
    if (makerId == null || colorId == null) return;
    setState(() {
      _saving = true;
      _error = null;
      _retry = null;
    });
    try {
      await ref
          .read(requestRepositoryProvider)
          .saveMaterialChoice(
            widget.requestId,
            widget.index,
            manufacturerId: makerId,
            colorId: colorId,
            sampleRequested: _sample,
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'مش قادرين نحفظ اختيارك دلوقتي · جرّب تاني';
        _retry = _save;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// كمّل: بنحفظ أي تغيير لسه معلّق، وبعدها المقاسات.
  Future<void> _next() async {
    await _save();
    if (!mounted) return;
    context.push('/request/${widget.requestId}/room/${widget.index}/size');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(journeyControllerProvider(widget.requestId));
    final ready = _journey.loaded && widget.index < _journey.rooms.length;
    final maker = _maker;
    return AppFlowBody(
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
              iconPaths: OmranIcons.alert,
              actionLabel: 'جرّب تاني',
              onAction: _retry,
            ),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : !ready
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _error ?? 'مش قادرين نقرأ الأوضة',
                  style: AppType.of(
                    context,
                  ).caption.copyWith(color: AppColors.danger),
                ),
                const SizedBox(height: AppSpace.x2),
                AppButtonSecondary(label: 'جرّب تاني', onPressed: _read),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppHero(
                  title: 'خامات $_roomName',
                  message:
                      'اختار المصنع، وبعدها اللون. ولو مش متأكد، '
                      'سيبها لفريق عمران وهو يرشّح لك.',
                ),
                const SizedBox(height: AppSpace.heroGap),
                const AppSectionLabel('المصنع'),
                const SizedBox(height: AppSpace.x2),
                for (final m in _makers) ...[
                  _MakerCard(
                    maker: m,
                    picked: m.id == _makerId,
                    onTap: () => _pickMaker(m),
                  ),
                  const SizedBox(height: AppSpace.blockGap),
                ],
                if (maker != null) ...[
                  const SizedBox(height: AppSpace.x1),
                  const AppSectionLabel('اللون'),
                  const SizedBox(height: AppSpace.x2),
                  Wrap(
                    spacing: AppSpace.x2,
                    runSpacing: AppSpace.x2,
                    children: <Widget>[
                      for (final c in maker.colors)
                        _ColorTile(
                          color: c,
                          picked: c.id == _colorId,
                          onTap: () => _pickColor(c.id),
                        ),
                    ],
                  ),
                  if (_colorId != null) ...[
                    const SizedBox(height: AppSpace.x4),
                    AppCard(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'عايز عينة من الخامة',
                          style: AppType.of(context).bodyStrong,
                        ),
                        subtitle: Text(
                          'هنبعتلك عينة اللون قبل التنفيذ.',
                          style: AppType.of(
                            context,
                          ).caption.copyWith(color: AppColors.ink2),
                        ),
                        value: _sample,
                        onChanged: _toggleSample,
                      ),
                    ),
                  ],
                ],
              ],
            ),
      primary: AppButton(
        label: 'كمّل لمقاسات $_roomName',
        onPressed: _loading || _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}

/// كارت المصنع: اسمه ونوعه وعدد ألوانه.
class _MakerCard extends StatelessWidget {
  const _MakerCard({
    required this.maker,
    required this.picked,
    required this.onTap,
  });

  final MaterialManufacturer maker;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      borderColor: picked ? AppColors.primary : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(maker.name, style: AppType.of(context).bodyStrong),
                const SizedBox(height: AppSpace.x1),
                Text(
                  '${_kindLabel(maker.kind)} · '
                  '${_colorCount(maker.colors.length)}',
                  style: AppType.of(
                    context,
                  ).caption.copyWith(color: AppColors.ink2),
                ),
              ],
            ),
          ),
          if (picked)
            AppIcon(OmranIcons.check, size: 18, color: AppColors.primary),
        ],
      ),
    );
  }

  static String _kindLabel(String kind) => switch (kind) {
    'countertop' => 'ألواح كونتر',
    'mdf' => 'MDF',
    'veneer' => 'قشرة خشب',
    'acrylic' => 'أكريليك',
    'fabric' => 'قماش',
    _ => 'خامة',
  };

  static String _colorCount(int count) =>
      count == 1 ? 'لون واحد' : '${arDigits(count)} ألوان';
}

/// لون واحد: مربع اللون واسمه. اللون نفسه بيتقرا من hex، ولو مفيش hex
/// بيرجع لمربع محايد بدل ما الشاشة تبان مكسورة.
class _ColorTile extends StatelessWidget {
  const _ColorTile({
    required this.color,
    required this.picked,
    required this.onTap,
  });

  final MaterialColorOption color;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.chipSquare),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.chipSquare),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s11,
            vertical: AppSpace.s7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.chipSquare),
            border: Border.all(
              color: picked ? AppColors.primary : AppColors.inputBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _swatch(color.hex),
              const SizedBox(width: AppSpace.x2),
              Text(
                color.nameAr.isEmpty ? color.code : color.nameAr,
                style: AppType.of(
                  context,
                ).chipLabel.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatch(String? hex) {
    final raw = (hex ?? '').replaceAll('#', '').trim();
    final value = raw.length == 6 ? int.tryParse(raw, radix: 16) : null;
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: value == null ? AppColors.oak200 : Color(0xFF000000 | value),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.inputBorder),
      ),
    );
  }
}
