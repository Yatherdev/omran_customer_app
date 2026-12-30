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
import '../../../widgets/app_feedback.dart';
import '../../../core/error_log.dart';
import '../../../core/workshop_info.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import 'account_hub_view.dart';
import 'delete_account_note.dart';
import '../../../core/app_failure.dart';
import '../../../../l10n/app_localizations.dart';

part 'account_hub_contact.dart';

/// حسابي hub: profile header + five groups + logout/delete.
class AccountHubScreen extends ConsumerWidget {
  const AccountHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider);
    final phone2 = ref.watch(_workshopPhone2Provider).valueOrNull ?? '';
    final whatsapp =
        ref.watch(_workshopPhoneProvider).valueOrNull ??
        WorkshopInfo.whatsappDial;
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
            error: (e, __) => AppErrorState(
              failure: failureFrom(e, operation: 'load_account'),
              title: l10n.loadAccountError,
              onRetry: () => ref.invalidate(profileProvider),
            ),
            data: (p) {
              if (p == null) {
                return Center(child: Text(l10n.noAccount));
              }
              final name = (p['full_name'] as String?)?.trim() ?? '';
              final phone = (p['phone'] as String?) ?? '';
              final language = (p['language'] as String?) == 'en'
                  ? l10n.english
                  : l10n.arabic;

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
                onReplacement: () => context.push('/account/legal/replacement'),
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
                onBack: () =>
                    context.canPop() ? context.pop() : context.go('/'),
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
    final l10n = AppLocalizations.of(context);
    final ok = await showOmranConfirm(
      context,
      title: l10n.logout,
      message: l10n.logoutMessage,
      confirmLabel: l10n.logout,
      cancelLabel: l10n.cancel,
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
    final l10n = AppLocalizations.of(context);
    String? serverReason;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => OmranDialog(
          title: l10n.deleteAccount,
          tone: OmranDialogTone.danger,
          icon: Icons.delete_outline_rounded,
          message: l10n.deleteAccountMessage,
          // سطر التحذير بيتحول لرسالة السيرفر لو الإجراء فشل.
          // لينك سياسة الخصوصية جوه الجملة نفسها، بنفس طريقة فتحها من
          // صف «سياسة الخصوصية» في الشاشة.
          note: serverReason,
          noteWidget: serverReason != null
              ? null
              : DeleteAccountNote(onPrivacy: () => _openPrivacy(ctx)),
          primaryLabel: l10n.deleteAccount,
          onPrimary: () async {
            try {
              await ref.read(accountRepositoryProvider).deleteAccount();
              if (ctx.mounted) Navigator.pop(ctx, true);
            } on AccountDeletionException catch (e) {
              if (ctx.mounted) {
                setDlg(
                  () => serverReason = e.messageFor(
                    isArabic: AppLocalizations.of(ctx).localeName != 'en',
                  ),
                );
              }
            } catch (e) {
              logError('account_hub_screen._confirmDelete', e);
              if (ctx.mounted) {
                setDlg(
                  () => serverReason = failureFrom(
                    e,
                    operation: 'delete_account',
                  ).message,
                );
              }
            }
          },
          secondaryLabel: l10n.cancel,
          onSecondary: () => Navigator.pop(ctx, false),
        ),
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }
}
