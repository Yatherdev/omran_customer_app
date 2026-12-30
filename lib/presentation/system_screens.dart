import 'package:flutter/material.dart';

import '../widgets/app_button.dart';
import '../core/store_link.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';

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
                Text(AppLocalizations.of(context).sysMaintenanceTitle, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.x2),
                Text(
                  message.isEmpty
                      ? AppLocalizations.of(context).sysMaintenanceBody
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
                Text(AppLocalizations.of(context).sysUpdateTitle, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.x2),
                Text(
                  AppLocalizations.of(context).sysUpdateBody,
                  style: AppText.of(context).body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.x4),
                AppButton(
                  label: AppLocalizations.of(context).sysUpdateButton,
                  icon: Icons.download_outlined,
                  onPressed: () => openStoreListing(context),
                ),
                const SizedBox(height: AppSpace.x2),
                AppButtonSecondary(
                    label: AppLocalizations.of(context).retry,
                    onPressed: onRetry),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
