import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/kit/app_sections.dart';
import '../../../widgets/bottom_nav.dart';
import '../../../widgets/app_card.dart';
import '../../../core/formatters.dart';
import '../../../widgets/hero_carousel.dart';
import '../../../widgets/hero_logo_badge.dart';
import '../../../widgets/open_order_button.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/app_section_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../notifications/notifications_screen.dart';
import '../request/journey_controller.dart';
import '../request/start_single_section.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../requests/requests_screen.dart'
    show myRequestsProvider, requestStatusLabel;
import '../../../widgets/app_refresh.dart';

/// Signed-in shell with the customer bottom bar.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    AppNavItem(label: 'الرئيسية', icon: Icons.home_outlined),
    AppNavItem(label: 'طلباتي', icon: Icons.assignment_outlined),
    AppNavItem(label: 'المحادثات', icon: Icons.chat_bubble_outline),
    AppNavItem(label: 'حسابي', icon: Icons.person_outline),
  ];

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => _onTap(context, i),
        items: _tabs,
      ),
    );
  }
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'صباح الخير';
  if (h < 18) return 'مساء الخير';
  return 'مساء النور';
}

/// «ابدأ طلب جديد»: رحلة التسعة خطوات، من اختيار النوع.
/// الاختيار الأول وبعدين الكاميرا على طول.
void _startSingle(BuildContext context, WidgetRef ref) {
  // اختيار الأوض قبل وجود المسودة عايش على مفتاح «new» في الكنترولر،
  // والكنترولر مش autoDispose فبيفضل في الذاكرة طول الجلسة. من غير
  // التصفير ده طلب جديد بيبدأ وأوضة من محاولة قديمة لسه مختارة.
  ref.invalidate(journeyControllerProvider('new'));
  context.push('/request/new/rooms');
}

/// Home: greeting, «اعرف التكلفة» brand card, live request card
/// with a 3-step progress line, and «اطلب بالقسم» grid.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// «المزيد» بتكشّر باقي الأقسام تحت الستة على طول، من غير شاشة جديدة.
  bool _showAllSections = false;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?)?.trim() ?? '';
    final requestsAsync = ref.watch(myRequestsProvider);
    final requests = requestsAsync.valueOrNull ?? const [];

    // كل فشل تحميل بيتسجل بمكانه: الشاشة + العملية + الكود.
    ref.listen(myRequestsProvider, (_, next) {
      final error = next.error;
      if (error != null) {
        AppErrorReporter.instance.report(
          screen: 'home_shell',
          operation: 'fetch_my_requests',
          error: error,
        );
      }
    });

    // Incomplete profile (name + phone + area) is gated by the router —
    // it sends the customer to /profile before any screen loads.

    // First live request = current work; drafts excluded.
    Map<String, dynamic>? current;
    for (final r in requests) {
      final status = r['status'] as String? ?? 'draft';
      final draft = r['draft'] as bool? ?? true;
      if (!draft && status != 'draft' &&
          !const {'delivered', 'closed', 'cancelled'}.contains(status)) {
        current = r;
        break;
      }
    }

    return SafeArea(
      child: AppRefresh(
        onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
          myRequestsProvider,
        ]),
        child: ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(), style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                    Text(
                      name.isEmpty ? 'أهلاً بيك' : name,
                      style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
                    ),
                  ],
                ),
              ),
              const _NotificationBell(),
            ],
          ),
          const SizedBox(height: AppSpace.x4),

          // Big brand card first: know the cost.
          _PriceCard(onStart: () => _startSingle(context, ref)),
          const SizedBox(height: AppSpace.x4),

          // كارت الحالة: رحلة الطلب لما يبقى فيه طلب، وكارت الهينت (منظر
          // بس، مش بيتضغط) لما ما يبقاش فيه.
          //
          // حالات التحميل والفشل: قبل كده كان فشل تحميل الطلبات بيطلع
          // كارت الهينت لعميل عنده طلب شغال، وده اللي كان بيخلي الشاشة
          // تبان مش في محلها.
          if (requestsAsync.isLoading && !requestsAsync.hasValue)
            const _CurrentRequestSkeleton()
          else if (requestsAsync.hasError)
            AppInlineError(failure: failureFrom(
                requestsAsync.error!,
                operation: 'fetch_my_requests',
              ),
              onRetry: () => ref.invalidate(myRequestsProvider),
            )
          else if (current != null)
            _CurrentRequestCard(request: current)
          else
            const _NoOrderHintCard(),
          const SizedBox(height: AppSpace.x4),

          // شبكة الأقسام: ستة أقسام بنفس كروت شاشة كل الأقسام، وكل كارت
          // بيبدأ طلب مفرد بالقسم بتاعه. «المزيد» تحتها بتكشّر الباقي.
          _HomeSectionsGrid(expanded: _showAllSections),
          const SizedBox(height: AppSpace.x3),

          // الأقسام المفردة: كلمة على اليمين قابلة للضغط، لينك نصي من غير
          // برواز ولا خلفية، بنفس لون وسمك نص التطبيق، وسهم صغير جنبها.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () =>
                  setState(() => _showAllSections = !_showAllSections),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpace.x2,
                  horizontal: AppSpace.x1,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showAllSections ? 'أقل' : 'المزيد',
                      style: AppText.of(context).body.copyWith(color: AppColors.body),
                    ),
                    const SizedBox(width: AppSpace.x1),
                    // RTL: chevron_right بيرسم «<» ناحية الشمال، يعني في
                    // اتجاه التقدّم جوه سكشن «المزيد».
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppColors.body,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.x4),

          Text(
            'من عمران للأثاث والتصنيع',
            style: AppText.of(context).caption.copyWith(color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.x2),
        ],
        ),
      ),
    );
  }
}

/// «اعرف التكلفة» hero card: rotating room photo, full lockup top-left,
/// Arabic headline, and the «ابدأ طلب جديد» camera-glass CTA.
class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final BorderRadius buttonRadius =
        BorderRadius.circular(AppRadius.control);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double cardWidth = constraints.maxWidth;
        return AppCard(
          padding: EdgeInsets.zero,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                const Positioned.fill(child: HeroCarousel()),
                // Dark scrim so the cream text and the logo stay readable.
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.heroScrimTop,
                          AppColors.heroScrimMiddle,
                          AppColors.heroScrimBottom,
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: cardWidth * 0.035,
                  left: cardWidth * 0.035,
                  child: HeroLogoBadge(cardWidth: cardWidth),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'إعـرف التكلفة',
                        style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading, fontFamily: AppText.kufi).copyWith(
                          color: AppColors.white),
                      ),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'إختار اللي تحبه وأرفع صورته. فريقنا يرجعلك بسعر مفصل',
                        style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.oak200),
                      ),
                      const SizedBox(height: AppSpace.x3),
                      // The button sizes itself: loose width constraints with
                      // the card width as the bound, so the circle can form.
                      Center(
                        child: OpenOrderButton(
                          height: 44,
                          color: AppColors.accentGold,
                          label: 'ابدأ طلب جديد',
                          labelStyle: Theme.of(context)
                              .textTheme
                              .labelLarge!
                              .copyWith(color: AppColors.onPrimary),
                          radius: buttonRadius,
                          onTap: onStart,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Live request summary on home: category, status chip, and a 3-step
/// progress line (الطلب / العرض والتعاقد / التنفيذ والتسليم).
class _CurrentRequestCard extends StatelessWidget {
  const _CurrentRequestCard({required this.request});

  final Map<String, dynamic> request;

  /// Milestone index reached for [status]:
  /// 0 = request received, 1 = quote/contract stage, 2 = production+delivery.
  static int _stageOf(String status) {
    if (const {'in_production', 'ready_for_delivery', 'delivered', 'closed'}
        .contains(status)) {
      return 2;
    }
    if (const {
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'contracted',
    }.contains(status)) {
      return 1;
    }
    return 0;
  }

  static const _steps = ['طلبك', 'العرض والتعاقد', 'التنفيذ والتسليم'];

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلبك';
    final status = request['status'] as String? ?? '';
    final stage = _stageOf(status);

    return AppCard(
      onTap: () => context.push('/request/${request['id']}'),
      padding: const EdgeInsets.all(AppSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.oak100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: AppColors.textBrown,
                ),
              ),
              const SizedBox(width: AppSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('طلبك الحالي', style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                    Text(category, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.x2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  requestStatusLabel(status),
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                    color: AppColors.sage700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          _StepProgress(steps: _steps, currentStage: stage),
        ],
      ),
    );
  }
}

/// كارت الحالة في الرئيسية لما العميل لسه ما عملش طلب.
///
/// نفس شكل [_CurrentRequestCard] — أيقونة، «طلبك الحالي»، عنوان، وسم،
/// وشريط الخطوات التلاتة — بس الكارت منظر بس: مش بيتضغط ومفيش زرار جواه.
///
/// الشريط بيتحرك لوحده دورتين بس كل مرة التطبيق يتفتح، وبعدها يسكت واقف
/// على أول خطوة. أول ما يبقى للعميل طلب حقيقي، الكارت ده يتشال ويظهر
/// [_CurrentRequestCard] مكانه.
class _NoOrderHintCard extends StatefulWidget {
  const _NoOrderHintCard();

  @override
  State<_NoOrderHintCard> createState() => _NoOrderHintCardState();
}

class _NoOrderHintCardState extends State<_NoOrderHintCard>
    with SingleTickerProviderStateMixin {
  /// عشان الحركة تشتغل مرة واحدة كل ما التطبيق يتفتح، مش كل مرة نرجع
  /// للرئيسية من تاب تاني.
  static bool _playedThisRun = false;

  static const _steps = ['طلبك', 'العرض والتعاقد', 'التنفيذ والتسليم'];
  static const _chipLabels = ['تم الاستلام', 'عرض السعر', 'قيد التنفيذ'];

  /// دورتين، كل دورة ٤.٥ ثانية.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 9000),
  );

  @override
  void initState() {
    super.initState();
    if (_playedThisRun) {
      // خلصت في نفس فتحة التطبيق: نبدأ من الآخر، واللي يساوي أول خطوة.
      _controller.value = 1;
    } else {
      _playedThisRun = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// الشريط بيمشي أسرع شوية من الدورة، وبيقف على الخطوة التالتة آخر كل
  /// دورة قبل ما الدورة اللي بعدها تبدأ. من غير الوقفة دي الخطوة التالتة
  /// بتعدّي في فريم واحد، ووسم «قيد التنفيذ» ما بيتشافش خالص.
  static const double _peakLead = 2.4;

  /// 0 = لسه في أول خطوة، 1 = خلصت الخطوة الأولى، 2 = خلصت التلاتة.
  double get _progress {
    final cycle = (_controller.value * 2) % 1.0;
    return (Curves.easeInOut.transform(cycle) * _peakLead).clamp(0.0, 2.0);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.x3),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _progress;
          // نفس الرقم اللي بيرسم الشريط هو اللي بيختار الوسم، عشان
          // الاتنين ما يختلفوش في أي فريم: الخطوة الشغالة = floor(progress).
          final stage = progress.floor().clamp(0, 2).toInt();
          final chipIsGold = stage == 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: AppSize.iconButton,
                    height: AppSize.iconButton,
                    decoration: BoxDecoration(
                      color: AppColors.oak100,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: const Icon(
                      Icons.assignment_outlined,
                      color: AppColors.textBrown,
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'طلبك الحالي',
                          style: text.caption.copyWith(color: AppColors.muted),
                        ),
                        Text(
                          'كده هتتابع طلبك',
                          style: text.sectionTitle
                              .copyWith(color: AppColors.heading),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.x2,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: chipIsGold ? AppColors.oak100 : AppColors.sage100,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      _chipLabels[stage],
                      style: text.caption.copyWith(
                        color: chipIsGold
                            ? AppColors.accentGold
                            : AppColors.sage700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x4),
              _HintStepBar(steps: _steps, progress: progress),
            ],
          );
        },
      ),
    );
  }
}

/// شريط الخطوات التلاتة في كارت الهينت: بيتعبّى من اليمين للشمال مع
/// [progress] من 0 لـ 2.
class _HintStepBar extends StatelessWidget {
  const _HintStepBar({required this.steps, required this.progress});

  final List<String> steps;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s18),
                child: _HintConnector(
                  fill: (progress - (i - 1)).clamp(0.0, 1.0).toDouble(),
                ),
              ),
            ),
          _HintNode(
            index: i,
            label: steps[i],
            progress: progress,
            text: text,
          ),
        ],
      ],
    );
  }
}

/// الخط بين خطوتين: رمادي، وبيتعبّى أخضر من اليمين للشمال.
class _HintConnector extends StatelessWidget {
  const _HintConnector({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: AppSize.hintBar,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.hairline,
                    borderRadius: BorderRadius.circular(AppRadius.hintBar),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: constraints.maxWidth * fill,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sage600,
                    borderRadius: BorderRadius.circular(AppRadius.hintBar),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// دايرة خطوة واحدة: رمادية قبل، ذهبية وهي شغالة، خضراء بعلامة صح بعدها.
class _HintNode extends StatelessWidget {
  const _HintNode({
    required this.index,
    required this.label,
    required this.progress,
    required this.text,
  });

  final int index;
  final String label;
  final double progress;
  final AppText text;

  @override
  Widget build(BuildContext context) {
    final done = progress >= index + 1;
    final current = !done && progress >= index;
    final t = (progress - index).clamp(0.0, 1.0).toDouble();
    // نبضة بسيطة للدايرة الشغالة: تكبر وتصغر في نص الخطوة.
    final pulse = t < 0.5 ? t * 2 : (1 - t) * 2;
    final scale = current ? 1 + 0.12 * pulse : 1.0;

    final Color fill = done
        ? AppColors.sage600
        : current
            ? AppColors.accentGold
            : AppColors.oak100;
    final Color border = done
        ? AppColors.sage600
        : current
            ? AppColors.accentGold
            : AppColors.hairline;

    return Column(
      children: [
        Transform.scale(
          scale: scale,
          child: Container(
            width: AppSize.stepNode,
            height: AppSize.stepNode,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: border, width: 2),
            ),
            child: Center(
              child: done
                  ? const Icon(Icons.check, size: 15, color: AppColors.white)
                  : Text(
                      arDigits(index + 1),
                      style: text.caption.copyWith(
                        color: current ? AppColors.white : AppColors.muted,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        SizedBox(
          width: AppSize.stepLabelWidth,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.caption.copyWith(
              color: done || current ? AppColors.textBrown : AppColors.oak500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Horizontal 3-step progress line: filled line up to [currentStage],
/// nodes for each step, labels underneath.
class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.steps, required this.currentStage});

  final List<String> steps;
  final int currentStage;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: i <= currentStage
                      ? AppColors.sage600
                      : AppColors.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < currentStage
                      ? AppColors.sage600
                      : i == currentStage
                          ? AppColors.accentGold
                          : AppColors.oak100,
                  border: Border.all(
                    color: i <= currentStage
                        ? AppColors.sage600
                        : AppColors.hairline,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: i < currentStage
                      ? const Icon(Icons.check,
                          size: 15, color: AppColors.white)
                      : Text(
                          arDigits(i + 1),
                          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                            color: i == currentStage
                                ? AppColors.onPrimary
                                : AppColors.muted),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 74,
                child: Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                    color: i <= currentStage
                        ? AppColors.textBrown
                        : AppColors.oak500),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
/// جرس الإشعارات مع عدّاد غير المقروء.
class _NotificationBell extends ConsumerWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider).valueOrNull ?? 0;
    return IconButton(
      tooltip: 'الإشعارات',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}

/// شكل كارت الطلب وهو بيتحمّل: نفس الكارت بمساحة فاضية بنفس المقاسات،
/// عشان الصفحة ما تنطش لما البيانات توصل.
class _CurrentRequestSkeleton extends StatelessWidget {
  const _CurrentRequestSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          AppSkeleton(height: 34, width: 210, radius: 12),
          SizedBox(height: AppSpace.x3),
          AppSkeleton(height: 26, radius: 12),
        ],
      ),
    );
  }
}


/// شبكة الأقسام اللي على الرئيسية: ستة أقسام بنفس كروت شاشة كل الأقسام
/// (`AppSectionCard` جوه `AppSectionGrid`)، وكل كارت بيبدأ طلب مفرد بالقسم
/// بتاعه زي شاشة الأقسام بالظبط، من غير أي تصميم جديد.
class _HomeSectionsGrid extends ConsumerStatefulWidget {
  const _HomeSectionsGrid({this.expanded = false});

  /// لما true بتظهر باقي الأقسام تحت الستة اللي على الرئيسية.
  final bool expanded;

  @override
  ConsumerState<_HomeSectionsGrid> createState() => _HomeSectionsGridState();
}

class _HomeSectionsGridState extends ConsumerState<_HomeSectionsGrid> {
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
                title: s.title,
                caption: s.caption,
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
