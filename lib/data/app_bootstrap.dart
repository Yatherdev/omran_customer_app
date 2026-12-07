import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Startup gates read once per session: maintenance_mode,
/// maintenance_message_ar, min_customer_app_build.
class BootstrapConfig {
  const BootstrapConfig({
    required this.maintenanceMode,
    required this.maintenanceMessage,
    required this.minBuild,
    required this.appBuild,
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final int minBuild;
  final int appBuild;

  bool get updateRequired => appBuild < minBuild;
}

final bootstrapConfigProvider = FutureProvider<BootstrapConfig>((ref) async {
  final client = Supabase.instance.client;
  final rows = await client
      .from('app_config')
      .select('key, value')
      .inFilter('key', [
        'maintenance_mode',
        'maintenance_message_ar',
        'min_customer_app_build',
      ]);
  String str(String k) {
    for (final r in rows) {
      if (r['key'] == k) {
        final v = r['value'];
        if (v == null) return '';
        return v is String ? v : v.toString();
      }
    }
    return '';
  }

  final info = await PackageInfo.fromPlatform();
  return BootstrapConfig(
    maintenanceMode: str('maintenance_mode') == 'true',
    maintenanceMessage: str('maintenance_message_ar'),
    minBuild: int.tryParse(str('min_customer_app_build')) ?? 0,
    appBuild: int.tryParse(info.buildNumber) ?? 0,
  );
});
