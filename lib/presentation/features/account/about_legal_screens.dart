import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/legal/legal_doc.dart';
import '../../../core/workshop_info.dart';
import '../../../core/formatters.dart';
import 'account_scaffold.dart';
import 'about_view.dart';
import 'legal_view.dart';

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
    // الودجت واحد للتلات صفحات: نفس الكود، والوثيقة بس هي اللي بتختلف.
    return AccountScaffold(
      title: title,
      child: OmranLegalView(doc: doc),
    );
  }
}
