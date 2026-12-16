import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';

/// Shown instead of the app while app_config.maintenance_mode is true.
class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.build_outlined,
                    size: 64, color: AppColors.muted),
                const SizedBox(height: AppSpacing.x4),
                Text('الورشة تحت الصيانة', style: AppText.section),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  message.isEmpty
                      ? 'بنحدّث التطبيق حاليًا. جرّب تاني بعد شوية.'
                      : message,
                  style: AppText.bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when the installed build is older than
/// app_config.min_customer_app_build.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.system_update_alt_outlined,
                    size: 64, color: AppColors.primary),
                const SizedBox(height: AppSpacing.x4),
                Text('محتاج تحديث', style: AppText.section),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'فيه نسخة أحدث من التطبيق فيها ميزات وتحسينات مهمة. '
                  'حدّث التطبيق وارجع تاني.',
                  style: AppText.bodyMedium
                      .copyWith(color: AppColors.muted, height: 1.7),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.x4),
                AppButton(label: 'حدّثت؟ جرّب تاني', onPressed: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
