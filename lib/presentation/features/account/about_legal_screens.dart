import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';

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
        ],
      ),
    );
  }
}

/// سياسة الاستبدال / الشروط والأحكام / سياسة الخصوصية [spec 12k]:
/// fixed headings; body text is published by the owner before launch.
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.headings,
  });

  final String title;
  final List<String> headings;

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: title,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          for (final h in headings) ...[
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h, style: AppText.section),
                  const SizedBox(height: AppSpacing.x2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.x3),
                    decoration: BoxDecoration(
                      color: AppColors.clay100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'النص الكامل هيُعرض هنا فور اعتماده.',
                      style: AppText.caption.copyWith(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
          ],
          const SizedBox(height: AppSpacing.x2),
          Text(
            'آخر تحديث: ${DateFormat('MMMM y', 'ar').format(DateTime.now())}',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
