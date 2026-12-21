import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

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
            Text('عمران', style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
            const SizedBox(height: AppSpace.s2),
            Text('من عمران للأثاث والتصنيع',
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
            'بنصنع أثاث على مقاس بيتك: من أول صورة تبعتهلنا، لمراجعة المقاسات، '
            'لعرض السعر، لحد التسليم والتركيب.',
            style: AppText.of(context).body.copyWith(color: AppColors.body),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        const OmranGroupLabel('بيانات الشركة'),
        OmranGroupCard(children: [
          OmranKvLine(label: 'العنوان', value: address),
          OmranKvLine(label: 'أرقام التواصل', value: omranLtr(phones)),
          OmranKvLine(label: 'مواعيد العمل', value: hours, last: true),
        ]),
        const SizedBox(height: AppSpace.s16),
        const OmranGroupLabel('التطبيق'),
        OmranGroupCard(children: [
          OmranKvLine(label: 'الإصدار', value: version, last: true),
        ]),
        const SizedBox(height: AppSpace.s16),
        const OmranGroupLabel('قانوني'),
        OmranGroupCard(children: [
          OmranListRow(
              icon: Icons.privacy_tip_outlined,
              label: 'سياسة الخصوصية',
              onTap: onPrivacy),
          OmranListRow(
              icon: Icons.description_outlined,
              label: 'الشروط والأحكام',
              onTap: onTerms),
          OmranListRow(
              icon: Icons.autorenew_rounded,
              label: 'سياسة الاستبدال',
              onTap: onReplacement),
        ]),
      ],
    );
  }
}
