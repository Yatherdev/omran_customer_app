import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';

final _sentProvider = FutureProvider.family<
    ({Map<String, dynamic>? request, String? expertName}), String>(
  (ref, requestId) async {
    final repo = ref.watch(requestRepositoryProvider);
    final request = await repo.fetchRequest(requestId);
    String? expertName;
    final expertId = request?['assigned_expert_id'] as String?;
    if (expertId != null) {
      final row = await repo.client
          .from('profiles')
          .select('full_name')
          .eq('id', expertId)
          .maybeSingle();
      expertName = row?['full_name'] as String?;
    }
    return (request: request, expertName: expertName);
  },
);

/// C6 Sent and status [p26]: confirmation, free quote promise, stage
/// timeline, assigned expert name. AI pre-analysis label stays honest:
/// "استرشادي، مش سعر".
class SentScreen extends ConsumerWidget {
  const SentScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = ref.watch(_sentProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: Text('الطلب #${requestId.substring(0, 8)}')),
      body: request.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل حالة الطلب',
          onRetry: () => ref.invalidate(_sentProvider(requestId)),
        ),
        data: (s) {
          final expertName = s.expertName;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              const Icon(Icons.check_circle, color: AppColors.sage700, size: 56),
              const SizedBox(height: AppSpacing.x2),
              Text('وصلنا طلبك', style: AppText.display, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.x1),
              Text(
                'مراجعة الخبير وعرض السعر مجانيين',
                style: AppText.body.copyWith(color: AppColors.textBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x6),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stage(Icons.check_circle_outline, 'استلمنا طلبك', 'تم', true),
                    _stage(Icons.auto_awesome_outlined, 'تحليل مبدئي للصور', 'استرشادي، مش سعر', true),
                    _stage(
                      Icons.person_outline,
                      'مراجعة الخبير',
                      expertName == null ? 'الرد خلال 24 ساعة' : 'الرد خلال 24 ساعة · $expertName',
                      false,
                    ),
                    _stage(Icons.request_quote_outlined, 'عرض السعر المفصل', '', false),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x6),
              AppButton(
                label: 'راسل الخبير',
                onPressed: () => context.go('/chat'),
              ),
              const SizedBox(height: AppSpacing.x2),
              AppButton(
                label: 'الرئيسية',
                style: AppButtonStyle.outline,
                onPressed: () => context.go('/home'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stage(IconData icon, String title, String subtitle, bool done) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
      child: Row(
        children: [
          Icon(icon, color: done ? AppColors.sage700 : AppColors.oak400, size: 22),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyMedium),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: AppText.tiny),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
