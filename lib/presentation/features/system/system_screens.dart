import 'package:flutter/material.dart';

import '../../../widgets/app_button.dart';
import '../../../core/theme/theme.dart';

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
            padding: const EdgeInsets.all(AppSpace.screenPadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.build_outlined,
                    size: 64, color: AppColors.muted),
                const SizedBox(height: AppSpace.x4),
                Text('الورشة تحت الصيانة', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.x2),
                Text(
                  message.isEmpty
                      ? 'بنحدّث التطبيق حاليًا. جرّب تاني بعد شوية.'
                      : message,
                  style: AppText.of(context).body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.muted),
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
            padding: const EdgeInsets.all(AppSpace.screenPadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.system_update_alt_outlined,
                    size: 64, color: AppColors.primary),
                const SizedBox(height: AppSpace.x4),
                Text('محتاج تحديث', style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.x2),
                Text(
                  'فيه نسخة أحدث من التطبيق فيها ميزات وتحسينات مهمة. '
                  'حدّث التطبيق وارجع تاني.',
                  style: AppText.of(context).body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.x4),
                AppButton(label: 'جرّب تاني', onPressed: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
