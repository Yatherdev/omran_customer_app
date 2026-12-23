import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_links.dart';

import '../../../data/account_repository.dart';
import '../../../data/warranty_repository.dart';
import '../../../data/auth_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/feedback.dart';
import '../../../core/error_log.dart';
import '../../../core/workshop_info.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'account_hub_view.dart';

/// حسابي hub: profile header + five groups + logout/delete.
class AccountHubScreen extends ConsumerWidget {
  const AccountHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final phone2 = ref.watch(_workshopPhone2Provider).valueOrNull ?? '';
    final whatsapp =
        ref.watch(_workshopPhoneProvider).valueOrNull ?? WorkshopInfo.whatsappDial;
    final warrantyActive =
        ref.watch(_hasActiveWarrantyProvider).valueOrNull ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppRefresh(
        onRefresh: () => refreshAll(ref, [
          profileProvider,
          _hasActiveWarrantyProvider,
          myWarrantiesProvider,
          _workshopPhoneProvider,
          _workshopPhone2Provider,
        ]),
        child: SafeArea(
          child: profile.when(
            loading: () => const AppLoadingBar(),
            error: (_, __) => AppErrorState(
              title: 'مش قادرين نحمّل حسابك',
              onRetry: () => ref.invalidate(profileProvider),
            ),
            data: (p) {
              if (p == null) {
                return const Center(child: Text('مفيش حساب'));
              }
              final name = (p['full_name'] as String?)?.trim() ?? '';
              final phone = (p['phone'] as String?) ?? '';
              final language =
                  (p['language'] as String?) == 'en' ? 'English' : 'عربي';

              return AccountHubView(
                name: name,
                phone: phone,
                whatsappNumber: whatsapp,
                phone2: phone2,
                language: language,
                warrantyActive: warrantyActive,
                onDetails: () => context.push('/account/details'),
                onFinance: () => context.push('/account/finance'),
                onLanguage: () => context.push('/account/language'),
                onPassword: () => context.push('/account/password'),
                onWarranties: () => context.push('/account/warranties'),
                onComplaint: () => context.push('/account/complaint'),
                onAbout: () => context.push('/account/about'),
                onReplacement: () =>
                    context.push('/account/legal/replacement'),
                onTerms: () => context.push('/account/legal/terms'),
                onWhatsapp: () => _contact(context, ref, whatsapp: true),
                onCall: () => _contact(context, ref, whatsapp: false),
                onCallSecond: () => _launchPhone(
                  context,
                  phone2.trim().isEmpty ? WorkshopInfo.phone2Dial : phone2,
                  whatsapp: false,
                ),
                onLogout: () => _confirmLogout(context, ref),
                onDelete: () => _confirmDelete(context, ref),
                onPrivacy: () => _openPrivacy(context),
                onBack: () => context.canPop() ? context.pop() : context.go('/'),
              );
              },
          ),
        ),
      ),
    );
  }

  /// واتساب / اتصل بينا: open directly, no route. Number comes from
  /// app_config.workshop_phone at runtime.
  Future<void> _contact(
    BuildContext context,
    WidgetRef ref, {
    required bool whatsapp,
  }) async {
    String? phone;
    try {
      phone = await ref.read(accountRepositoryProvider).fetchWorkshopPhone();
    } catch (e) {
      logError('account_hub_screen._contact', e);
      phone = null;
    }
    if (phone == null || phone.isEmpty) {
      phone = whatsapp ? WorkshopInfo.whatsappDial : WorkshopInfo.phone1Dial;
    }
    if (!context.mounted) return;
    await _launchPhone(context, phone, whatsapp: whatsapp);
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showOmranConfirm(
      context,
      title: 'تسجيل الخروج',
      message: 'هتخرج من حسابك على الجهاز ده. بياناتك وطلباتك هتفضل محفوظة، وتقدر ترجع تسجل دخول في أي وقت.',
      confirmLabel: 'تسجيل الخروج',
      cancelLabel: 'إلغاء',
      // الخروج مش إجراء تدميري: البيانات محفوظة، فأيقونة خروج ونغمة تأكيد،
      // والأحمر مسيب للحذف وإلغاء الطلب.
      tone: OmranDialogTone.confirm,
      icon: Icons.logout_rounded,
    );
    if (ok == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    String? serverReason;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => OmranDialog(
          title: 'حذف الحساب',
          tone: OmranDialogTone.danger,
          icon: Icons.delete_outline_rounded,
          message: 'لو أكدت، الحساب هيتقفل ومش هتقدر تسجل دخول تاني بنفس الرقم.',
          // سطر التحذير بيتحول لرسالة السيرفر لو الإجراء فشل.
          // لينك سياسة الخصوصية جوه الجملة نفسها، بنفس طريقة فتحها من
          // صف «سياسة الخصوصية» في الشاشة.
          note: serverReason,
          noteWidget: serverReason != null
              ? null
              : DeleteAccountNote(onPrivacy: () => _openPrivacy(ctx)),
          primaryLabel: 'حذف الحساب',
          onPrimary: () async {
            try {
              await ref.read(accountRepositoryProvider).deleteAccount();
              if (ctx.mounted) Navigator.pop(ctx, true);
            } on AccountDeletionException catch (e) {
              if (ctx.mounted) setDlg(() => serverReason = e.message);
            } catch (e) {
              logError('account_hub_screen._confirmDelete', e);
              if (ctx.mounted) {
                setDlg(() => serverReason = 'حصلت مشكلة، جرّب تاني.');
              }
            }
          },
          secondaryLabel: 'إلغاء',
          onSecondary: () => Navigator.pop(ctx, false),
        ),
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }
}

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
    await _tryLaunch(Uri.parse('tel:$dial'));
    return;
  }
  // واتساب: الرقم بالكود الدولي (20…) هو اللي بيفتح المحادثة على طول.
  // wa.me لوحده بيفتح المتصفح أو شيت «إرسال إلى…» بدل المحادثة.
  final intl = _intlDigits(phone);
  final text = Uri.encodeComponent('عايز أستفسر عن طلب');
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
              'واتساب مش متاح على الجهاز. تقدر تتصل بينا أو تنسخ الرقم.',
              textAlign: TextAlign.center,
              style: AppText.of(ctx).body.copyWith(color: AppColors.body),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.call_outlined),
            title: const Text('اتصل بينا'),
            onTap: () {
              Navigator.pop(ctx);
              _tryLaunch(Uri.parse('tel:$intl'));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_all_outlined),
            title: const Text('انسخ الرقم'),
            onTap: () {
              Clipboard.setData(ClipboardData(text: '+$intl'));
              Navigator.pop(ctx);
              showOmranToast(ctx, 'الرقم اتنسخ');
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
  showOmranToast(context, 'مش قادرين نفتح صفحة الخصوصية، جرّب تاني.');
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
final _hasActiveWarrantyProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref.watch(realtimeDbTickProvider);
  try {
    final list = await ref.watch(myWarrantiesProvider.future);
    return list.any((w) => w.isActive);
  } catch (e) {
    logError('account_hub_screen._hasActiveWarrantyProvider', e);
    return false;
  }
});




/// جملة دايلوج حذف الحساب، وفيها «سياسة الخصوصية» لينك بيتفتح بنفس مسار
/// الشاشة ([openPrivacyPolicy]).
class DeleteAccountNote extends StatefulWidget {
  const DeleteAccountNote({super.key, required this.onPrivacy});

  final VoidCallback onPrivacy;

  @override
  State<DeleteAccountNote> createState() => _DeleteAccountNoteState();
}

class _DeleteAccountNoteState extends State<DeleteAccountNote> {
  final TapGestureRecognizer _privacy = TapGestureRecognizer();

  @override
  void initState() {
    super.initState();
    _privacy.onTap = widget.onPrivacy;
  }

  @override
  void dispose() {
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppText.of(context).caption.copyWith(color: AppColors.error);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          const TextSpan(
            text: 'هيتشال حسابك وبياناتك الشخصية، وسجل طلباتك يفضل من غير اسمك. التفاصيل في ',
          ),
          TextSpan(
            text: 'سياسة الخصوصية',
            recognizer: _privacy,
            style: const TextStyle(
              color: AppColors.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}
