import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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

  /// صفحة التطبيق على المتجر — «جرّب تاني» لوحده مش بينفع لو النسخة القديمة
  /// هي المثبتة.
  static Future<void> _openStore(BuildContext context) async {
    final uri = Uri.parse(
        'https://play.google.com/store/apps/details?id=com.omranco.customer');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('افتح المتجر وحدّث التطبيق من هناك.')),
      );
    }
  }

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
                AppButton(
                  label: 'حدّث التطبيق',
                  icon: Icons.download_outlined,
                  onPressed: () => _openStore(context),
                ),
                const SizedBox(height: AppSpace.x2),
                AppButtonSecondary(label: 'جرّب تاني', onPressed: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
