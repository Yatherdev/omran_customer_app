import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';

/// صفحة التطبيق على المتجر — الطريقة الوحيدة في التطبيق لفتحها.
///
/// مش بنقدر نحدّث التطبيق من جوه نفسه: جوجل بلاي هو اللي بيعمل التحديث،
/// والقرار بتاعه من إعدادات الجهاز. اللي نقدر نعمله هو إننا نفتح الصفحة.
Future<void> openStoreListing(BuildContext context) async {
  final uri = Uri.parse(
      'https://play.google.com/store/apps/details?id=com.omranco.customer');
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).sysOpenStore)),
    );
  }
}
