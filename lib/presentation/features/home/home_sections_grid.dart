import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_section_card.dart';
import '../../../widgets/app_sections.dart';
import '../../../widgets/omran_dialogs.dart';
import '../new_request/start_single_section.dart';
import '../../../l10n/app_localizations.dart';

/// شبكة الأقسام اللي على الرئيسية: ستة أقسام بنفس كروت شاشة كل الأقسام
/// (`AppSectionCard` جوه `AppSectionGrid`)، وكل كارت بيبدأ طلب مفرد بالقسم
/// بتاعه زي شاشة الأقسام بالظبط، من غير أي تصميم جديد.
class HomeSectionsGrid extends ConsumerStatefulWidget {
  const HomeSectionsGrid({super.key, this.expanded = false});

  /// لما true بتظهر باقي الأقسام تحت الستة اللي على الرئيسية.
  final bool expanded;

  @override
  ConsumerState<HomeSectionsGrid> createState() => _HomeSectionsGridState();
}

class _HomeSectionsGridState extends ConsumerState<HomeSectionsGrid> {
  /// الأقسام اللي بتظهر على الرئيسية. الترتيب بيتاخد من `omranSections`
  /// نفسه (مش من الليستة دي) عشان يفضل زي شاشة كل الأقسام.
  static const List<String> _homeSections = <String>[
    'kitchen',
    'dressing',
    'bedroom',
    'kids',
    'sofa',
    'dining',
  ];

  /// مفتاح القسم اللي بيتفتح دلوقتي، بيقفل باقي الكروت لحد ما يخلص.
  String? _starting;
  String? _error;

  Future<void> _start(OmranSection section) async {
    if (_starting != null) return;
    setState(() {
      _starting = section.id;
      _error = null;
    });
    final String? error = await startSingleSection(
      context: context,
      ref: ref,
      section: section,
      screen: 'home_shell',
    );
    if (!mounted) return;
    setState(() {
      _starting = null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = <OmranSection>[
      for (final OmranSection s in omranSections)
        if (_homeSections.contains(s.id)) s,
      if (widget.expanded)
        for (final OmranSection s in omranSections)
          if (!_homeSections.contains(s.id)) s,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSectionGrid(
          children: <Widget>[
            for (final OmranSection s in sections)
              AppSectionCard(
                title: s.titleFor(l10n),
                caption: s.captionFor(l10n),
                icon: s.icon,
                onTap: _starting == null ? () => _start(s) : null,
              ),
          ],
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: AppSpace.x2),
          OmranBanner(
            message: _error!,
            tone: OmranBannerTone.danger,
            iconPaths: OmranIcons.alert,
          ),
        ],
      ],
    );
  }
}
