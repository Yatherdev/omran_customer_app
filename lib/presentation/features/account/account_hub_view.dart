import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/omran_kit.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

/// جسم «حسابي» زي التصميم المعتمد: أفاتار في النص، الاسم والرقم تحته،
/// وعنوان رمادي صغير فوق كل كارت أبيض.
///
/// ملاحظة: قسم «العناوين» مش موجود هنا عن قصد — اتشال من التطبيق في e76c85c
/// ومفيش شاشة وراه.
class AccountHubView extends StatelessWidget {
  const AccountHubView({
    super.key,
    required this.name,
    required this.phone,
    required this.whatsappNumber,
    required this.language,
    required this.onDetails,
    required this.onFinance,
    required this.onLanguage,
    required this.onPassword,
    required this.onWarranties,
    required this.onComplaint,
    required this.onAbout,
    required this.onReplacement,
    required this.onTerms,
    required this.onWhatsapp,
    required this.onCall,
    this.onCallSecond,
    this.phone2 = '',
    required this.onLogout,
    required this.onDelete,
    required this.onPrivacy,
    this.warrantyActive = false,
    this.bell,
    this.onBack,
  });

  final String name;
  final String phone;

  /// رقم الواتساب اللي بيتفتح عليه المحادثة.
  final String whatsappNumber;

  /// الرقم التاني للورشة. لو فاضي الصف بيتخفي — ممنوع صف فاضي.
  final String phone2;
  final String language;
  final VoidCallback onDetails;
  final VoidCallback onFinance;
  final VoidCallback onLanguage;
  final VoidCallback onPassword;
  final VoidCallback onWarranties;
  final VoidCallback onComplaint;
  final VoidCallback onAbout;
  final VoidCallback onReplacement;
  final VoidCallback onTerms;
  final VoidCallback onWhatsapp;
  final VoidCallback onCall;
  final VoidCallback? onCallSecond;
  final VoidCallback onLogout;
  final VoidCallback onDelete;

  /// سياسة الخصوصية على الويب — نفس الصفحة اللي بتفتح من شاشة التسجيل.
  final VoidCallback onPrivacy;
  final bool warrantyActive;
  final Widget? bell;

  /// زرار الرجوع الدايرة اللي فوق يمين. لو null مكانه بيفضل محجوز.
  final VoidCallback? onBack;

  /// أول حرف من الاسم — اللي جوه الأفاتار.
  String _initial(BuildContext context) {
    final n = name.trim();
    if (n.isEmpty) {
      return uiCopy(AppLocalizations.of(context), ar: '؟', en: '?');
    }
    final c = n.characters.first;
    // الحروف اللاتينية بس هي اللي بتتكبر؛ العربي «أ» لو اتكبرت بتتحول لـ«ا».
    return RegExp(r'[a-zA-Z]').hasMatch(c) ? c.toUpperCase() : c;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s8,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        // زرار الرجوع فوق على اليمين، وتحته العنوان والسطر الصغير — زي
        // التصميم المعتمد. الجرس (لو موجود) على الناحية التانية.
        Row(
          children: [
            if (onBack != null) OmranBackButton(onTap: onBack!),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: bell ?? const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.account,
              style: AppText.of(
                context,
              ).pageTitle.copyWith(color: AppColors.heading),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        // الأفاتار والاسم والرقم في النص.
        Center(
          child: Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.hairline),
            ),
            child: Text(
              _initial(context),
              style: AppText.of(
                context,
              ).pageTitle.copyWith(color: AppColors.heading),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        Center(
          child: Text(
            name.isEmpty ? l10n.account : name,
            textAlign: TextAlign.center,
            style: AppText.of(
              context,
            ).sectionTitle.copyWith(color: AppColors.heading),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        Center(
          child: Text(
            omranPhone(phone),
            textAlign: TextAlign.center,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.muted),
          ),
        ),
        const SizedBox(height: AppSpace.s20),

        _SectionLabel(l10n.personalData),
        _Card(
          children: [
            _Row(
              icon: Icons.person_outline,
              label: l10n.personalData,
              onTap: onDetails,
            ),
            _Row(
              icon: Icons.language_outlined,
              label: l10n.language,
              meta: language,
              onTap: onLanguage,
            ),
            _Row(
              icon: Icons.lock_outline,
              label: l10n.accountPassword,
              onTap: onPassword,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        _SectionLabel(l10n.myContent),
        _Card(
          children: [
            _Row(
              icon: Icons.account_balance_wallet_outlined,
              label: l10n.finances,
              onTap: onFinance,
            ),
            _Row(
              icon: Icons.verified_outlined,
              label: l10n.warranties,
              onTap: onWarranties,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        _SectionLabel(l10n.support),
        _Card(
          children: [
            _Row(
              icon: Icons.chat_bubble_outline,
              label: l10n.whatsapp,
              onTap: onWhatsapp,
            ),
            _Row(icon: Icons.call_outlined, label: l10n.callUs, onTap: onCall),
            if (phone2.trim().isNotEmpty)
              _Row(
                icon: Icons.call_outlined,
                label: l10n.callSecondNumber,
                onTap: onCallSecond,
              ),
            _Row(
              icon: Icons.flag_outlined,
              label: l10n.complaint,
              onTap: onComplaint,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        _SectionLabel(l10n.aboutApp),
        _Card(
          children: [
            _Row(
              icon: Icons.info_outline,
              label: l10n.aboutOmran,
              onTap: onAbout,
            ),
            _Row(
              icon: Icons.assignment_return_outlined,
              label: l10n.replacementPolicy,
              onTap: onReplacement,
            ),
            _Row(
              icon: Icons.description_outlined,
              label: l10n.termsAndConditions,
              onTap: onTerms,
            ),
            _Row(
              icon: Icons.privacy_tip_outlined,
              label: l10n.privacyPolicy,
              onTap: onPrivacy,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        _Card(
          children: [
            _Row(
              icon: Icons.logout_rounded,
              label: l10n.logout,
              danger: true,
              onTap: onLogout,
            ),
            _Row(
              icon: Icons.delete_outline_rounded,
              label: l10n.deleteAccount,
              danger: true,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );
  }
}

/// العنوان الرمادي الصغير اللي فوق كل كارت.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.s4,
        bottom: AppSpace.s8,
      ),
      child: Text(
        text,
        textAlign: TextAlign.start,
        style: AppText.of(context).caption
            .copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.muted),
      ),
    );
  }
}

/// الكارت الأبيض اللي شايل الصفوف، بفواصل بينها.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.dividerSoft),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// صف واحد: أيقونة يمين، الليبل، والسهم شمال.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    this.meta,
    this.danger = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? meta;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? AppColors.error : AppColors.heading;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppIconSize.base,
              color: danger ? AppColors.error : AppColors.heading,
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Text(
                label,
                style: AppText.of(
                  context,
                ).body.copyWith(color: AppColors.body).copyWith(color: ink),
              ),
            ),
            if (meta != null && meta!.isNotEmpty) ...[
              Text(
                meta!,
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.muted),
              ),
              const SizedBox(width: AppSpace.s8),
            ],
            // في RTL الأيقونة دي بتتقلب، فبتطلع سهم على الشمال زي المرجع.
            Icon(
              Icons.chevron_right,
              size: AppIconSize.base,
              color: AppColors.faint,
            ),
          ],
        ),
      ),
    );
  }
}
