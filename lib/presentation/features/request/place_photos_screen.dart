import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';

/// C29 Place photos (optional) [p23]: explains the step is optional,
/// lists the three guided shots, opens C16 or goes back.
class PlacePhotosScreen extends StatelessWidget {
  const PlacePhotosScreen({super.key, required this.requestId});

  final String requestId;

  static const _shots = [
    ('الحيطة كاملة', 'أرضية وسقف ظاهرين'),
    ('الزاوية', 'زاوية المكان اللي هيتحط فيه'),
    ('شريط القياس', 'مقاس تقريبي للشكل'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('صور المكان')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AppCard(
            color: AppColors.oak100,
            child: Column(
              children: [
                Text('الخطوة دي اختيارية', style: AppText.section),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'الخبير ممكن يبدأ بالشكل والخامات. لو احتاج مقاسات هيطلب منك صور المكان في وقتها',
                  style: AppText.body.copyWith(color: AppColors.textBrown),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          Text('لو حابب تضيفها دلوقتي', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          for (var i = 0; i < _shots.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.x2),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.x3),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.oak200,
                      child: Text('${i + 1}', style: AppText.caption),
                    ),
                    const SizedBox(width: AppSpacing.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_shots[i].$1, style: AppText.bodyMedium),
                          Text(_shots[i].$2, style: AppText.tiny),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.x4),
          AppButton(
            label: 'افتح الكاميرا المرشدة',
            onPressed: () =>
                context.push('/request/$requestId/guided-camera'),
          ),
          const SizedBox(height: AppSpacing.x2),
          AppButton(
            label: 'أضفها لاحقاً',
            style: AppButtonStyle.outline,
            onPressed: () => context.pop(),
          ),
          const SizedBox(height: AppSpacing.x3),
          Text(
            'صور بيتك ما يراها غير الخبير والنجار المسؤولين عن طلبك',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
