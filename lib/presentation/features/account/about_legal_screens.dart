import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/legal/legal_doc.dart';
import '../../../core/workshop_info.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'account_scaffold.dart';

/// عن عمران والشاشات القانونية (سياسة الاستبدال / الشروط / الخصوصية).

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: 'عن عمران',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('عمران', style: AppText.brandDisplay),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'صوّر اللي عاجبك، والخبير يحسبهالك بند بند — من الاختيار للتركيب والتوصيل.',
                  style: AppText.body.copyWith(color: AppColors.textBrown),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'من عمران للأثاث والتصنيع',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          const AccountSectionLabel('التطبيق'),
          AccountGroup(rows: [
            AccountRow(
              icon: Icons.info_outline,
              label: 'الإصدار',
              trailing: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (_, snap) => Text(
                  snap.data?.version ?? '١.٠.٠',
                  style: AppText.caption,
                ),
              ),
              onTap: null,
            ),
            AccountRow(
              icon: Icons.privacy_tip_outlined,
              label: 'سياسة الخصوصية',
              onTap: () => context.push('/account/legal/privacy'),
            ),
          ]),
          const SizedBox(height: AppSpacing.x4),
          const AccountSectionLabel('بيانات الشركة'),
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(WorkshopInfo.name, style: AppText.section),
                const SizedBox(height: AppSpacing.x2),
                Text('العنوان', style: AppText.caption),
                const SizedBox(height: 4),
                Text(WorkshopInfo.address, style: AppText.body),
                const SizedBox(height: AppSpacing.x2),
                Text('مواعيد العمل', style: AppText.caption),
                const SizedBox(height: 4),
                Text(WorkshopInfo.hours, style: AppText.body),
                const SizedBox(height: AppSpacing.x2),
                Text('أرقام التواصل', style: AppText.caption),
                const SizedBox(height: 4),
                Text(
                  '${WorkshopInfo.phone1} و ${WorkshopInfo.phone2}',
                  style: AppText.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// سياسة الاستبدال والضمان / الشروط والأحكام / سياسة الخصوصية [spec 12k]:
/// نفس شكل الكارت الحالي، والنص الكامل جاي من ملف الوثيقة.
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.doc,
  });

  final String title;
  final LegalDoc doc;

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: title,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          if (doc.intro.isNotEmpty) ...[
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < doc.intro.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.x2),
                    Text(doc.intro[i], style: AppText.body),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
          ],
          for (final section in doc.sections) ...[
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(section.title, style: AppText.section),
                  const SizedBox(height: AppSpacing.x2),
                  for (var i = 0; i < section.lines.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Text(section.lines[i], style: AppText.body),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
          ],
          const SizedBox(height: AppSpacing.x2),
          const Text(
            kLegalLastUpdated,
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
