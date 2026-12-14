// SCREEN 11 — مين بيشوف طلبك وامتى
// The product's own rules: 24 working hours, 40% deposit, 7 production stages,
// a quote valid for 7 days. Nothing here is invented for a screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../request/order_steps.dart';
import '../../../widgets/app_skeleton.dart';
import '../../../widgets/app_timeline.dart';
import '../../../core/error_log.dart';

class WhoSeesScreen extends ConsumerStatefulWidget {
  const WhoSeesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<WhoSeesScreen> createState() => _WhoSeesScreenState();
}

class _WhoSeesScreenState extends ConsumerState<WhoSeesScreen> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(requestRepositoryProvider);
      final staffName = await repo.fetchAssignedStaffName(widget.requestId);
      if (!mounted) return;
      setState(() {
        _assignedName = staffName;
        _loading = false;
      });
    } catch (e) {
      logError('who_sees_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل التفاصيل، جرّب تاني';
        });
      }
    }
  }

  String? _assignedName;

  @override
  Widget build(BuildContext context) {
    final assigned = _assignedName;
    return AppFlowScaffold(
      title: 'مين بيشوف طلبك وامتى',
      steps: OrderSteps.single, step: 5,
      onBack: () => context.pop(),
      banner: _error == null
          ? null
          : AppBanner(message: _error!, tone: AppBannerTone.danger, icon: Icons.error_outline),
      body: _loading
          ? const AppSkeletonList(rows: 4)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(assigned ?? 'فريق عمران', style: AppType.hero),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        assigned == null
                            ? 'هنحدد المسؤول خلال المراجعة'
                            : 'مسؤول طلبك من أول صورة لحد التسليم',
                        style: AppType.caption.copyWith(color: AppColors.ink2),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      const Text(
                        'بيفتح صورك بنفسه ويقرأ ملاحظاتك قبل أي مكالمة',
                        style: AppType.tiny,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppTimelineStop(
                        title: 'مراجعة فنية خلال ٢٤ ساعة عمل',
                        subtitle: 'التصميم والمقاسات والخامات',
                        state: TimelineState.current,
                      ),
                      const AppTimelineStop(
                        title: 'أي تغيير مقترح بيوصلك لوحده وتوافق عليه',
                        subtitle: 'مفيش تغيير من غير موافقتك',
                      ),
                      const AppTimelineStop(
                        title: 'عرض السعر ساري ٧ أيام',
                        subtitle: 'ببنود واضحة وإجمالي واحد',
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                const AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('بعد ما توافق', style: AppType.bodyStrong),
                      SizedBox(height: AppSpace.x2),
                      Text('عقد وديبوزيت ٤٠٪', style: AppType.caption),
                      SizedBox(height: AppSpace.x1),
                      Text('٧ مراحل تصنيع بصور كل مرحلة', style: AppType.caption),
                      SizedBox(height: AppSpace.x1),
                      Text('التركيب والتسليم والضمان من التسليم', style: AppType.caption),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x4),
                const AppBanner(
                  message: 'مفيش دفع قبل عرض السعر. مش هنسألك عن حاجة كتبتها. السعر مش بيتغير من غير عرض جديد توافق عليه.',
                  tone: AppBannerTone.warning,
                  icon: Icons.verified_outlined,
                ),
              ],
            ),
      primary: AppButton(
        label: 'تابع طلبك',
        onPressed: () => context.push('/request/${widget.requestId}/tracking'),
      ),
    );
  }
}
