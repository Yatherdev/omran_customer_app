import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/legal/legal_doc.dart';
import '../../../core/workshop_info.dart';
import '../../../core/formatters.dart';
import 'account_scaffold.dart';
import 'about_view.dart';
import 'legal_shared.dart';
import 'legal_view.dart';
import 'privacy_view.dart';
import 'terms_view.dart';

/// عن عمران والشاشات القانونية (سياسة الاستبدال / الشروط / الخصوصية).

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: 'عن عمران',
      child: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snap) => AboutOmranView(
          address: WorkshopInfo.address,
          // أرقام التليفون لاتينية ومعزولة LTR (ADR 004).
          phones:
              '${ltrIsolate(WorkshopInfo.phone1Dial)} و ${ltrIsolate(WorkshopInfo.phone2Dial)}',
          hours: WorkshopInfo.hours,
          // رقم الإصدار معرّف لاتيني زي باقي المعرّفات (ADR 004).
          version: ltrIsolate(snap.data?.version ?? '1.0.0'),
          onPrivacy: () => context.push('/account/legal/privacy'),
          onTerms: () => context.push('/account/legal/terms'),
          onReplacement: () => context.push('/account/legal/replacement'),
        ),
      ),
    );
  }
}

/// سياسة الاستبدال والضمان / الشروط والأحكام / سياسة الخصوصية:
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
    // الخصوصية والشروط على شكل صفحة القراية الجديد، وسياسة الاستبدال
    // لسه على الودجت القديم.
    final sections = [
      for (final s in doc.sections)
        OmranLegalSection(title: s.title, lines: s.lines),
    ];
    final Widget body = switch (title) {
      'سياسة الخصوصية' => PrivacyView(
          sections: sections,
          updatedLabel: kLegalLastUpdated,
          versionLabel: 'الإصدار ١',
        ),
      'الشروط والأحكام' => TermsView(
          sections: sections,
          updatedLabel: kLegalLastUpdated,
          versionLabel: 'الإصدار ١',
        ),
      _ => OmranLegalView(doc: doc),
    };
    return AccountScaffold(title: title, child: body);
  }
}
