import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

/// جسم «حسابي» على السلم. الشاشة بتحسب البيانات وبتبعتها هنا، والملاحة
/// بتفضل في الشاشة عبر الكولباكات.
///
/// ملاحظة: قسم «العناوين» مش موجود هنا عن قصد — اتشال من التطبيق في e76c85c.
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
    required this.onSupport,
    required this.onLogout,
    required this.onDelete,
    this.warrantyActive = false,
    this.bell,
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
  final VoidCallback onSupport;
  final VoidCallback onLogout;
  final VoidCallback onDelete;
  final bool warrantyActive;
  final Widget? bell;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenPadding,
        AppSpace.s8,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        Row(
          children: [
            if (bell != null) bell!,
            if (bell != null) const SizedBox(width: AppSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('حسابي', style: AppText.of(context).title),
                  const SizedBox(height: 2),
                  Text('عضوية عمران',
                      style: AppText.of(context)
                          .caption
                          .copyWith(color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),

        // كارت العضوية: نفس الودجت المعتمد، بيتغير مكانه بس.
        _MembershipCard(name: name, phone: phone, onTap: onDetails),
        const SizedBox(height: AppSpace.s16),

        const OmranGroupLabel('بياناتي'),
        OmranGroupCard(children: [
          OmranListRow(
            icon: Icons.person_outline,
            label: 'بياناتي',
            onTap: onDetails,
          ),
          OmranListRow(
            icon: Icons.language_outlined,
            label: 'اللغة',
            meta: language,
            onTap: onLanguage,
          ),
          OmranListRow(
            icon: Icons.lock_outline,
            label: 'كلمة المرور',
            onTap: onPassword,
          ),
        ]),
        const SizedBox(height: AppSpace.s16),

        const OmranGroupLabel('محتواي'),
        OmranGroupCard(children: [
          OmranListRow(
            iconPaths: OmranKitIcons.money,
            label: 'حسابي المالي',
            onTap: onFinance,
          ),
          OmranListRow(
            icon: Icons.verified_outlined,
            label: 'الضمانات',
            meta: warrantyActive ? 'سارية' : null,
            onTap: onWarranties,
          ),
        ]),
        const SizedBox(height: AppSpace.s16),

        const OmranGroupLabel('الدعم'),
        OmranGroupCard(children: [
          OmranListRow(
            icon: Icons.chat_outlined,
            label: 'واتساب',
            meta: omranLtr(whatsappNumber),
            chevron: false,
            onTap: onWhatsapp,
          ),
          OmranListRow(
            icon: Icons.call_outlined,
            label: 'اتصل بينا',
            meta: omranLtr(phone),
            chevron: false,
            onTap: onCall,
          ),
          if (phone2.trim().isNotEmpty)
            OmranListRow(
              icon: Icons.call_outlined,
              label: 'اتصل بينا — الرقم التاني',
              meta: omranLtr(phone2),
              chevron: false,
              onTap: onCallSecond,
            ),
          OmranListRow(
            icon: Icons.chat_bubble_outline,
            label: 'الشكوى',
            onTap: onComplaint,
          ),
          OmranListRow(
            icon: Icons.info_outline,
            label: 'عن عمران',
            onTap: onAbout,
          ),
          OmranListRow(
            icon: Icons.assignment_return_outlined,
            label: 'سياسة الاستبدال',
            onTap: onReplacement,
          ),
          OmranListRow(
            icon: Icons.description_outlined,
            label: 'الشروط والأحكام',
            onTap: onTerms,
          ),
        ]),
        const SizedBox(height: AppSpace.s16),

        OmranGroupCard(children: [
          OmranListRow(
            icon: Icons.logout_rounded,
            label: 'تسجيل الخروج',
            onTap: onLogout,
          ),
          OmranListRow(
            icon: Icons.delete_outline_rounded,
            label: 'حذف الحساب',
            danger: true,
            onTap: onDelete,
          ),
        ]),
      ],
    );
  }
}

/// كارت العضوية على السلم: اسم ١٦/٧٠٠ ورقم ١٠/٤٠٠، بنفس تدرّج الثيم.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard(
      {required this.name, required this.phone, required this.onTap});

  final String name;
  final String phone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.s14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.membershipCardTop, AppColors.membershipCardBottom],
          ),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name.isEmpty ? 'حسابي' : name,
                style: AppText.of(context).section),
            const SizedBox(height: 2),
            Text(omranLtr(phone),
                style: AppText.of(context)
                    .tiny
                    .copyWith(color: AppColors.fieldLabel)),
          ],
        ),
      ),
    );
  }
}
