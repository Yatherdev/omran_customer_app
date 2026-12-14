// مش مستخدمة في الرحلة بعد التوحيد.
// SCREEN 4 — المكان
// Replaces the old optional place-photos explainer. Readiness is required,
// the three shots are not.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_drop_zone.dart';
import '../../../widgets/app_flow_scaffold.dart';
import 'order_steps.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_level_card.dart';
import '../../../widgets/app_section_label.dart';
import '../../../widgets/app_toast.dart';

class PlacePhotosScreen extends ConsumerStatefulWidget {
  const PlacePhotosScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<PlacePhotosScreen> createState() => _PlacePhotosScreenState();
}

class _PlacePhotosScreenState extends ConsumerState<PlacePhotosScreen> {
  final _picker = ImagePicker();
  String? _ready;
  final Set<String> _shots = {};
  bool _saving = false;
  String? _error;

  Future<void> _pickShot(String key) async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1920, imageQuality: 85);
      if (file == null) return;
      await ref.read(requestRepositoryProvider).addPhoto(
            requestId: widget.requestId,
            slotKey: key,
            bytes: await file.readAsBytes(),
            kind: 'place',
            sort: _shots.length,
          );
      setState(() => _shots.add(key));
    } catch (_) {
      showAppToast(context, 'مش قادرين نرفع الصورة');
    }
  }

  Future<void> _next() async {
    setState(() => _saving = true);
    try {
      if (_ready != null) {
        await ref.read(requestRepositoryProvider).savePlaceReady(widget.requestId, _ready!);
      }
      // طلب الفرش الكامل مقاساته جوه أوضه، فبنروح على المراجعة.
      final request =
          await ref.read(requestRepositoryProvider).fetchRequest(widget.requestId);
      final hasRooms =
          ((request?['rooms'] as List?) ?? const []).isNotEmpty;
      if (!mounted) return;
      context.push('/request/${widget.requestId}/${hasRooms ? 'priorities' : 'fields'}');
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowScaffold(
      title: 'المكان',
      steps: OrderSteps.single, step: 2,
      onBack: () => context.pop(),
      busy: _saving,
      banner: _error == null
          ? null
          : AppBanner(message: _error!, tone: AppBannerTone.danger, iconPaths: OmranIcons.alert),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHero(
            title: 'وين المكان اللي هيتنفذ فيه',
            message: 'صورة التصميم = النتيجة، وصورة المكان = المساحة. الصور اختيارية، بس بتوفر على الخبير مكالمة.',
          ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('المكان جاهز للتصنيع؟'),
          const SizedBox(height: AppSpace.x2),
          AppLevelCard(
            title: 'جاهز، موجود وجاهز',
            caption: 'نقدر نيجي نقيس في أي وقت',
            selected: _ready == 'ready',
            onTap: () => setState(() => _ready = 'ready'),
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppLevelCard(
            title: 'لسه تحت التشطيب',
            caption: 'بناخد المقاسات ونستنى التشطيب',
            selected: _ready == 'finishing',
            onTap: () => setState(() => _ready = 'finishing'),
          ),
          const SizedBox(height: AppSpace.x4),
          const AppSectionLabel('صور المكان (اختياري)'),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: [
              Expanded(child: _shot('front', 'من الأمام', OmranIcons.camera)),
              const SizedBox(width: AppSpace.x2),
              Expanded(child: _shot('side', 'من الجانب', OmranIcons.camera)),
              const SizedBox(width: AppSpace.x2),
              Expanded(child: _shot('video', 'فيديو قصير', OmranIcons.video)),
            ],
          ),
          const SizedBox(height: AppSpace.x4),
          const AppBanner(
            message: 'مش هتقدر تصوّر دلوقتي؟ عادي، كمّل — الصور بتساعد الخبير بس مش شرط.',
            tone: AppBannerTone.info,
            iconPaths: OmranIcons.info,
          ),
        ],
      ),
      primary: AppButton(
        label: 'تخطّي، كمّل للمقاسات',
        onPressed: _saving ? null : _next,
      ),
      secondary: AppButtonSecondary(
        label: 'كمّل بالصور',
        onPressed: _saving ? null : _next,
      ),
    );
  }

  Widget _shot(String key, String label, String icon) {
    return AppDropZone(
      label: label,
      hint: _shots.contains(key) ? 'تم' : '',
      iconPaths: icon,
      onTap: () => _pickShot(key),
    );
  }
}
