import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/app_image.dart';

/// C27 Color detail [p20]: specs + apply-to-photo or request-sample.
/// Recolor preview is Batch 2 behind flag recolor_preview_enabled.
class ColorDetailScreen extends ConsumerStatefulWidget {
  const ColorDetailScreen({
    super.key,
    required this.requestId,
    required this.color,
  });

  final String requestId;
  final CatalogColor color;

  @override
  ConsumerState<ColorDetailScreen> createState() => _ColorDetailScreenState();
}

class _ColorDetailScreenState extends ConsumerState<ColorDetailScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String okMsg) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(okMsg)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyToPhoto() async {
    final photos = await ref
        .read(requestRepositoryProvider)
        .fetchPhotos(widget.requestId);
    if (!mounted) return;
    if (photos.isEmpty) {
      // No photos yet: apply to the whole request.
      await _apply(null);
      return;
    }
    final picked = await showModalBottomSheet<RequestPhoto?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: AppIcon(OmranIcons.list, size: 20),
              title: const Text('على الطلب كله'),
              onTap: () => Navigator.pop(ctx, null),
            ),
            for (final p in photos)
              ListTile(
                leading: AppIcon(OmranIcons.image, size: 20),
                title: Text(p.slotKey ?? 'صورة'),
                onTap: () => Navigator.pop(ctx, p),
              ),
          ],
        ),
      ),
    );
    if (picked == null && !context.mounted) return;
    await _apply(picked);
  }

  Future<void> _apply(RequestPhoto? photo) {
    final c = widget.color;
    return _run(() async {
      await ref.read(requestRepositoryProvider).addMaterialChoice(
            requestId: widget.requestId,
            requestPhotoId: photo?.id,
            manufacturerId: c.manufacturerId,
            colorId: c.id,
          );
      if (mounted) context.pop();
    }, 'تم اختيار اللون');
  }

  Future<void> _requestSample() {
    final c = widget.color;
    return _run(() async {
      await ref.read(requestRepositoryProvider).addMaterialChoice(
            requestId: widget.requestId,
            manufacturerId: c.manufacturerId,
            colorId: c.id,
            note: 'طلب عينة حقيقية',
            sampleRequested: true,
          );
      if (mounted) context.pop();
    }, 'طلبنا العينة، هيوصلك تنبيه لما تتجهز');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    final makers = ref.watch(_makerProvider(c.manufacturerId));

    return Scaffold(
      appBar: AppBar(title: Text('${c.code} · ${c.nameAr}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: c.swatchPath != null && c.swatchPath!.startsWith('http')
                  ? AppImage(url: c.swatchPath!)
                  : Container(
                      color: _hex(c.hex) ?? AppColors.oak300,
                      child: AppIcon(OmranIcons.palette, size: 48, color: AppColors.oak500),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('المصنع', makers.valueOrNull?.name ?? '...'),
                _row('الخامة', c.texture ?? c.finish ?? '-'),
                _row('السُمك', c.thicknessMm == null ? '-' : '${c.thicknessMm} مم'),
                _row('التشطيب', c.finish ?? '-'),
                _row('المقاس', c.sheetSize ?? '-'),
                _row(
                  'فئة السعر',
                  makers.valueOrNull == null ? '-' : '\$' * makers.valueOrNull!.tier,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'ألوان الشاشة تقريبية. اللون النهائي يتأكد بالعينة الحقيقية',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.x4),
          AppButton(
            label: 'استخدمه على صورة...',
            isLoading: _busy,
            onPressed: _applyToPhoto,
          ),
          const SizedBox(height: AppSpacing.x2),
          AppButton(
            label: 'اطلب عينة حقيقية',
            style: AppButtonStyle.outline,
            onPressed: _busy ? null : _requestSample,
          ),
          const SizedBox(height: AppSpacing.x4),
          AppButton(
            label: 'التالي: التفاصيل',
            style: AppButtonStyle.outline,
            onPressed: () =>
                context.push('/request/${widget.requestId}/details'),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: AppText.bodyMedium.copyWith(color: AppColors.textBrown)),
            Flexible(child: Text(v, style: AppText.bodyMedium)),
          ],
        ),
      );
}

final _makerProvider = FutureProvider.family<({String name, int tier}), String>(
  (ref, makerId) async {
    final makers = await ref.watch(catalogRepositoryProvider).fetchManufacturers();
    final m = makers.where((x) => x.id == makerId).firstOrNull;
    return (name: m?.name ?? '', tier: m?.priceTier ?? 1);
  },
);

Color? _hex(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? null : Color(v);
}
