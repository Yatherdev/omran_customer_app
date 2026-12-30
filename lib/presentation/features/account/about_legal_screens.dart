import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/legal/legal_doc.dart';
import '../../../core/legal/legal_localized.dart';
import '../../../core/workshop_info.dart';
import '../../../core/formatters.dart';
import 'account_scaffold.dart';
import 'about_view.dart';
import 'legal_view.dart';
import 'privacy_view.dart';
import 'terms_view.dart';
import '../../../l10n/app_localizations.dart';

/// عن عمران والشاشات القانونية (سياسة الاستبدال / الشروط / الخصوصية).

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: AppLocalizations.of(context).aboutOmran,
      child: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snap) => AboutOmranView(
          // العنوان والمواعيد بلغة الواجهة: الإنجليزي للعميل الأجنبي.
          address: AppLocalizations.of(context).localeName == 'en'
              ? WorkshopInfo.addressEn
              : WorkshopInfo.address,
          // أرقام التليفون لاتينية ومعزولة LTR (ADR 004).
          phones:
              '${ltrIsolate(WorkshopInfo.phone1Dial)} و ${ltrIsolate(WorkshopInfo.phone2Dial)}',
          // الأرقام لاتينية في الإنجليزي، والكلام العربي زي ما الورشة كتبته.
          hours: AppLocalizations.of(context).localeName == 'en'
              ? WorkshopInfo.hoursEn
              : AppFormats.of(AppLocalizations.of(context).localeName)
                  .latinDigits(WorkshopInfo.hours),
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
/// نوع الصفحة القانونية — الشكل بيتحدد بيه، مش بنص العنوان، فأي تعديل في
/// عنوان الصفحة مش بيوقّعها على الودجت القديم.
enum LegalKind { privacy, terms, other }

class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    this.doc,
    this.kind = LegalKind.other,
  });

  final String title;

  /// وثيقة الشكل القديم (سياسة الاستبدال). صفحات الخصوصية والشروط بتقرا
  /// وثيقتها بنفسها بلغة الواجهة.
  final LegalDoc? doc;
  final LegalKind kind;

  @override
  Widget build(BuildContext context) {
    // الخصوصية والشروط على شكل صفحة القراية الجديد، وسياسة الاستبدال
    // لسه على الودجت القديم. الصفحتين بيقروا المستند الجاهز بنفسهم.
    final Widget body = switch (kind) {
      LegalKind.privacy => const PrivacyView(),
      LegalKind.terms => const TermsView(),
      LegalKind.other => OmranLegalView(
          doc: doc ??
              replacementWarrantyDocFor(AppLocalizations.of(context).localeName),
        ),
    };
    return AccountScaffold(title: title, child: body);
  }
}
