import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../widgets/omran_kit.dart';
import '../../../core/screen_labels.dart';

/// «عن عمران» على السلم: اسم، فقرة تعريف، بيانات الشركة، التطبيق، ولينكات
/// قانونية. كل المحتوى جاي من الشاشة (WorkshopInfo) — مفيش نص متثبت هنا.
class AboutOmranView extends StatelessWidget {
  const AboutOmranView({
    super.key,
    required this.address,
    required this.phones,
    required this.hours,
    required this.version,
    required this.onPrivacy,
    required this.onTerms,
    required this.onReplacement,
  });

  final String address;
  final String phones;
  final String hours;
  final String version;
  final VoidCallback onPrivacy;
  final VoidCallback onTerms;
  final VoidCallback onReplacement;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s8,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        Column(
          children: [
            Text(AppLocalizations.of(context).appTitle,
                style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
            const SizedBox(height: AppSpace.s2),
            Text(aboutTagline(AppLocalizations.of(context)),
                style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        Container(
          padding: const EdgeInsets.all(AppSpace.s14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadow.card,
          ),
          child: Text(
            AppLocalizations.of(context).aboutBody,
            style: AppText.of(context).body.copyWith(color: AppColors.body),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        OmranGroupLabel(AppLocalizations.of(context).companyDetails),
        OmranGroupCard(children: [
          OmranKvLine(
              label: AppLocalizations.of(context).docAddress, value: address),
          OmranKvLine(
              label: AppLocalizations.of(context).contactNumbers,
              value: omranLtr(phones)),
          OmranKvLine(
              label: AppLocalizations.of(context).workingHours,
              value: hours,
              last: true),
        ]),
        const SizedBox(height: AppSpace.s16),
        OmranGroupLabel(AppLocalizations.of(context).theApp),
        OmranGroupCard(children: [
          OmranKvLine(
              label: AppLocalizations.of(context).versionLabel,
              value: version,
              last: true),
        ]),
        const SizedBox(height: AppSpace.s16),
        OmranGroupLabel(AppLocalizations.of(context).legalSection),
        OmranGroupCard(children: [
          OmranListRow(
              icon: Icons.privacy_tip_outlined,
              label: AppLocalizations.of(context).privacyPolicy,
              onTap: onPrivacy),
          OmranListRow(
              icon: Icons.description_outlined,
              label: AppLocalizations.of(context).termsAndConditions,
              onTap: onTerms),
          OmranListRow(
              icon: Icons.autorenew_rounded,
              label: AppLocalizations.of(context).replacementPolicy,
              onTap: onReplacement),
        ]),
      ],
    );
  }
}
