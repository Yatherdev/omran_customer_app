part of 'account_hub_screen.dart';

/// رقم الورشة اللي بيتفتح عليه الواتساب — نفس الرقم اللي بيتطبع جنب الصف.
final _workshopPhoneProvider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(accountRepositoryProvider).fetchWorkshopPhone() ??
        WorkshopInfo.whatsappDial;
  } catch (e) {
    logError('account_hub_screen._workshopPhoneProvider', e);
    return WorkshopInfo.whatsappDial;
  }
});

/// الرقم التاني للورشة — الصف بيختفي لو القيمة فاضية.
final _workshopPhone2Provider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(accountRepositoryProvider).fetchWorkshopPhone2();
  } catch (e) {
    logError('account_hub_screen._workshopPhone2Provider', e);
    return '';
  }
});

Future<void> _launchPhone(
  BuildContext context,
  String phone, {
  required bool whatsapp,
}) async {
  if (!whatsapp) {
    final dial = phone.replaceAll(RegExp('[^0-9]'), '');
    if (await _tryLaunch(Uri.parse('tel:$dial'))) return;
    if (!context.mounted) return;
    // الجهاز مش قادر يفتح تطبيق الاتصال — بنقول الرقم بدل ما الزرار يبان ميت.
    showOmranToast(
      context,
      AppLocalizations.of(context).callAppFailed(phone),
      tone: OmranDialogTone.danger,
    );
    return;
  }
  // واتساب: الرقم بالكود الدولي (20…) هو اللي بيفتح المحادثة على طول.
  // wa.me لوحده بيفتح المتصفح أو شيت «إرسال إلى…» بدل المحادثة.
  final intl = _intlDigits(phone);
  final text = Uri.encodeComponent(
      AppLocalizations.of(context).whatsappInquiryMessage);
  if (await _tryLaunch(Uri.parse('whatsapp://send?phone=$intl&text=$text'))) {
    return;
  }
  if (await _tryLaunch(Uri.parse('https://wa.me/$intl?text=$text'))) return;
  if (!context.mounted) return;
  // واتساب مش متاح على الجهاز: بديل واضح بدل رسالة خطأ.
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpace.x4),
            child: Text(
              AppLocalizations.of(ctx).whatsappUnavailable,
              textAlign: TextAlign.center,
              style: AppText.of(ctx).body.copyWith(color: AppColors.body),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.call_outlined),
            title: Text(AppLocalizations.of(ctx).callUs),
            onTap: () async {
              Navigator.pop(ctx);
              final opened = await _tryLaunch(Uri.parse('tel:$intl'));
              if (opened || !context.mounted) return;
              showOmranToast(
                context,
                AppLocalizations.of(context).callAppFailed(intl),
                tone: OmranDialogTone.danger,
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_all_outlined),
            title: Text(AppLocalizations.of(ctx).copyNumber),
            onTap: () {
              Clipboard.setData(ClipboardData(text: '+$intl'));
              Navigator.pop(ctx);
              showOmranToast(ctx, AppLocalizations.of(ctx).numberCopied);
            },
          ),
          const SizedBox(height: AppSpace.x2),
        ],
      ),
    ),
  );
}

/// سياسة الخصوصية بتفتح على الويب: نفس النسخة اللي جوه التطبيق واللي على
/// الصفحة العامة، عشان ميبقاش عندنا نسختين.
Future<void> _openPrivacy(BuildContext context) async {
  if (await openPrivacyPolicy()) return;
  if (!context.mounted) return;
  showOmranToast(context, AppLocalizations.of(context).privacyOpenFailed);
}

/// أرقام واتساب بالكود الدولي: 01507116315 → 201507116315،
/// و+201507116315 تفضل زي ما هي.
String _intlDigits(String phone) {
  var digits = phone.replaceAll(RegExp('[^0-9]'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.startsWith('0')) digits = '20${digits.substring(1)}';
  return digits;
}

Future<bool> _tryLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    logError('account_hub_screen._launchPhone', e);
    return false;
  }
}


/// هل عند العميل ضمان ساري؟ اللي بيحدد كلمة «سارية» جنب ضماناتي.
///
/// المصدر هو `get_my_warranties` — نفس اللي شاشة ضماناتي بتقرا منه. جدول
/// `warranties` القديم مبقى مصدر الضمانات خلاص.
final hasActiveWarrantyProvider = FutureProvider.autoDispose<bool>((ref) async {
    ref.watch(realtimeTickProvider(DbTickKind.orders));
  try {
    final list = await ref.watch(myWarrantiesProvider.future);
    return list.any((w) => w.isActive);
  } catch (e) {
    logError('account_hub_screen.hasActiveWarrantyProvider', e);
    return false;
  }
});
