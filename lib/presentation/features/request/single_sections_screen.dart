// «أقسام الطلب المفرد»، الشاشة اللي بتفتح من الرئيسية تحت كارت «فرش أثاث كامل».
//
// كل كارت قسم بيبدأ طلب مفرد بالوضع single وبالقسم المختار: المسودة
// بتتعمل على طول بالقسم، والأوضة بتتحفظ في الطلب، والرحلة بتكمل من
// صور القسم ده. الكروت نفس كروت شاشة اختيار الأوض: نفس الأيقونة والاسم
// والكابشن والبرواز (AppSectionCard)، اتنين في كل صف (AppSectionGrid).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_sections.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_banner.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_card.dart';
import 'full_furnishing_journey.dart';
import 'order_steps.dart';
import 'section_content.dart';
import '../../../core/error_log.dart';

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

  /// كابشن القسم زي ما هو في شاشة اختيار الأوض: بيتحسب من حقول القسم.
  String _caption(String nameAr) {
    final n = fieldsForRoom(nameAr).length;
    if (n == 1) return 'حقل واحد';
    if (n == 2) return 'حقلين';
    return '${arDigits(n)} حقول';
  }

  /// بيبدأ طلب مفرد بالقسم ده: مسودة + أوضة واحدة محفوظة، وبعدها الصور.
  Future<void> _start(OmranSection section) async {
    if (_starting != null) return;
    setState(() {
      _starting = section.id;
      _error = null;
    });
    try {
      final name = section.title.trim();
      final rows =
          await ref.read(catalogRepositoryProvider).fetchCategories();
      final byName = <String, Category>{
        for (final c in rows) c.nameAr.trim(): c,
      };
      // القسم لازم يكون له فئة في الداتابيز قبل ما نحفظ أي حاجة،
      // وإلا الطلب بيتسجل من غير قسم ورسالة الخطأ تبقى عامة.
      final category = byName[name];
      if (category == null || category.id.isEmpty) {
        setState(
          () => _error = 'القسم «$name» مش متاح دلوقتي، جرّب تاني بعد شوية',
        );
        return;
      }
      final categoryId = category.id;
      final room = PickedRoom(
        roomKey: roomKeyFor(name),
        categoryId: categoryId,
        nameAr: name,
      );
      final repo = ref.read(requestRepositoryProvider);
      final id = await repo.createDraft(
        categoryId: categoryId,
        mode: OrderJourneyMode.single,
      );
      // الأوضة بتتحفظ في الطلب من الأول، فالرحلة تعرف قسمها وأسئلته
      // ومقاساته، وشاشة اختيار الأوضة تفتح والقسم مختار.
      await repo.saveJourneyRooms(
        id,
        <Map<String, dynamic>>[emptyRoom(room)],
        journeyMode: 'single',
        categoryId: categoryId,
      );
      ref.read(fullFurnishingProvider.notifier).state = FullFurnishingState(
        requestId: id,
        picked: <PickedRoom>[room],
        mode: OrderJourneyMode.single,
      );
      if (!mounted) return;
      // الشاشة دي هي «اختيار الأوضة» بس من برة الرحلة، فبندخل الرحلة من
      // أول خطوة: شاشة الاختيار والقسم مختار جاهز، وبعدها الكاميرا.
      context.push('/request/$id/rooms');
    } catch (e) {
      logError('single_sections_screen._start', e);
      if (mounted) setState(() => _error = 'مش قادرين نبدأ الطلب، جرّب تاني');
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      for (final s in omranSections)
        if (s.id != 'full_furnishing')
          AppSectionCard(
            title: s.title,
            caption: _caption(s.title.trim()),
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
          : AppBanner(
              message: _error!,
              tone: AppBannerTone.danger,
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
