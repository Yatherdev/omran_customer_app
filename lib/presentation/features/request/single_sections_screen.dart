// «أقسام الطلب المفرد»، الشاشة اللي بتفتح من الرئيسية تحت كارت «فرش أثاث كامل».
//
// كل كارت قسم بيبدأ طلب مفرد بالوضع single وبالقسم المختار: المسودة
// بتتعمل على طول بالقسم، والأوضة بتتحفظ في الطلب، والرحلة بتكمل من
// صور القسم ده. الكروت نفس كروت شاشة اختيار الأوض: نفس الأيقونة والاسم
// والكابشن والبرواز (AppSectionCard)، اتنين في كل صف (AppSectionGrid).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/kit/app_icons.dart';
import '../../../core/kit/app_sections.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import 'full_furnishing_journey.dart';
import 'order_steps.dart';
import 'start_single_section.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

class SingleSectionsScreen extends ConsumerStatefulWidget {
  const SingleSectionsScreen({super.key});

  @override
  ConsumerState<SingleSectionsScreen> createState() =>
      _SingleSectionsScreenState();
}

class _SingleSectionsScreenState extends ConsumerState<SingleSectionsScreen> {
  /// مفتاح القسم اللي بيتفتح دلوقتي، بيقفل باقي الكروت لحد ما يخلص.
  String? _starting;
  String? _error;

  // كابشن القسم هو وصفه بكلام العميل (s.caption)، زي شاشة اختيار الأوض.
  /// بيبدأ طلب مفرد بالقسم ده: مسودة + أوضة واحدة محفوظة، وبعدها الصور.
  /// البداية نفسها في `start_single_section` عشان الرئيسية تستخدمها كمان
  /// من غير تكرار.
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
      screen: 'single_sections_screen',
      openRoomPicker: true,
    );
    if (!mounted) return;
    setState(() {
      _starting = null;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      for (final s in omranSections)
        if (s.id != 'full_furnishing')
          AppSectionCard(
            title: s.title,
            caption: s.caption,
            icon: s.icon,
            onTap: _starting == null ? () => _start(s) : null,
          ),
    ];
    return AppFlowScaffold(
      title: 'أقسام الطلب المفرد',
      // الشاشة دي مش خطوة في رحلة: مفيش شريط خطوات ولا شريط أوض.
      steps: const OrderSteps(<String>[]),
      step: 1,
      showProgress: false,
      onBack: () => goBack(context),
      busy: _starting != null,
      banner: _error == null
          ? null
          : OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const AppHero(
            title: 'اطلب قسم لوحده',
            message:
                'اختار القسم اللي عايزه. هتمشي على صوره وملاحظاتها ومكانه وأسئلته ومقاساته، وبعدها الأولويات والميزانية وملاحظاتك والمراجعة.',
          ),
          const SizedBox(height: AppSpace.x4),
          AppSectionGrid(children: cards),
        ],
      ),
      secondary: AppButtonSecondary(
        label: 'رجوع',
        onPressed: () => goBack(context),
      ),
    );
  }
}
