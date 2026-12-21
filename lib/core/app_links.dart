import 'package:url_launcher/url_launcher.dart';

import 'error_log.dart';

/// صفحة سياسة الخصوصية وحذف الحساب المنشورة على الويب. جوجل بلاي بيطلب
/// لينك عام شغال، فالصفحة دي هي المرجع اللي بيتفتح من التطبيق.
const privacyPolicyUrl = 'https://yatherdev.github.io/omran-legal/';

/// بيفتح أي لينك في المتصفح الخارجي. بيرجّع false لو الفتح فشل.
Future<bool> openExternalUrl(String url) async {
  try {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    logError('app_links.openExternalUrl', e);
    return false;
  }
}

Future<bool> openPrivacyPolicy() => openExternalUrl(privacyPolicyUrl);
