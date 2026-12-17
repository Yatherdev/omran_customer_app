import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/kit/app_sections.dart';
import '../../../widgets/bottom_nav.dart';
import '../../../widgets/common.dart';
import '../../../widgets/hero_carousel.dart';
import '../../../widgets/hero_logo_badge.dart';
import '../../../widgets/open_order_button.dart';
import '../../../widgets/app_state_views.dart';
import '../../../widgets/app_full_furnishing_card.dart';
import '../../../widgets/app_send_photo_card.dart';
import '../../../widgets/app_skeleton.dart';
import '../notifications/notifications_screen.dart';
import '../request/full_furnishing_journey.dart';
import '../../../core/theme/theme.dart';
import '../requests/requests_screen.dart'
    show myRequestsProvider, requestStatusLabel;

/// Signed-in shell with the customer bottom bar (spec 05, navigation note).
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

/// «ابدأ طلب جديد»: نفس رحلة الفرش الكامل، بس لوضع الأوضة الواحدة.
/// الاختيار الأول وبعدين الكاميرا على طول.
void _startSingle(BuildContext context, WidgetRef ref) {
  ref.read(fullFurnishingProvider.notifier).state =
      const FullFurnishingState(mode: OrderJourneyMode.single);
  context.push('/request/new/rooms');
}

/// C3 Home [p15]: greeting, «اعرف التكلفة» brand card, live request card
/// with a 3-step progress line, and «اطلب بالقسم» grid.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?)?.trim() ?? '';
    final phone = (profile?['phone'] as String?)?.trim() ?? '';
    final area = (profile?['area'] as String?)?.trim() ?? '';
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
    final fullFurnishing =
        omranSections.firstWhere((s) => s.id == 'full_furnishing');

    // Incomplete profile (name + phone + area) goes through the completion
    // step before the customer can use the app.
    if (profileAsync.hasValue &&
        (name.isEmpty || phone.isEmpty || area.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/profile');
      });
    }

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
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(), style: AppText.of(context).caption),
                    Text(
                      name.isEmpty ? 'أهلاً بيك' : name,
                      style: AppText.of(context).title,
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

          // The status card: the order journey when there is an order, the
          // «ابعت صورة أوضتك» invite when there is not. Never empty.
          //
          // حالات التحميل والفشل: قبل كده كان فشل تحميل الطلبات بيطلع
          // «ابعت صورة أوضتك» لعميل عنده طلب شغال، وده اللي كان بيخلي
          // الشاشة تبان مش في محلها.
          if (requestsAsync.isLoading && !requestsAsync.hasValue)
            const _CurrentRequestSkeleton()
          else if (requestsAsync.hasError)
            AppInlineError(
              failure: failureFrom(
                requestsAsync.error!,
                operation: 'fetch_my_requests',
              ),
              onRetry: () => ref.invalidate(myRequestsProvider),
            )
          else if (current != null)
            _CurrentRequestCard(request: current)
          else
            AppSendPhotoCard(
              onTap: () => _startSingle(context, ref),
            ),
          const SizedBox(height: AppSpace.x4),

          // The one entry into the full-furnishing journey.
          AppFullFurnishingCard(
            title: fullFurnishing.title,
            caption: fullFurnishing.caption,
            onTap: () {
              ref.read(fullFurnishingProvider.notifier).state =
                  const FullFurnishingState(mode: OrderJourneyMode.full);
              context.push('/full-furnishing');
            },
          ),
          const SizedBox(height: AppSpace.x3),

          // الأقسام المفردة: كلمة على اليمين قابلة للضغط، لينك نصي من غير
          // برواز ولا خلفية، بنفس لون وسمك نص التطبيق، وسهم صغير جنبها.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () => context.push('/sections'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpace.x2,
                  horizontal: AppSpace.x1,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('المزيد', style: AppText.of(context).body),
                    const SizedBox(width: AppSpace.x1),
                    const Icon(
                      Icons.chevron_left,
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
            style: AppText.of(context).caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.x2),
        ],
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
                          Color(0xB32B1A12),
                          Color(0x552B1A12),
                          Color(0xCC2B1A12),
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
                        style: AppText.of(context).brandDisplay.copyWith(
                          color: AppColors.white,
                          fontSize: context.sizes.f(22),
                        ),
                      ),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'إختار اللي تحبه وأرفع صورته. فريقنا يرجعلك بسعر مفصل',
                        style: AppText.of(context).body.copyWith(color: AppColors.oak200),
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
                    Text('طلبك الحالي', style: AppText.of(context).caption),
                    Text(category, style: AppText.of(context).section),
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
                  style: AppText.of(context).caption.copyWith(
                    color: AppColors.sage700,
                    fontWeight: FontWeight.w700,
                  ),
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
                          '${i + 1}',
                          style: AppText.of(context).caption.copyWith(
                            color: i == currentStage
                                ? AppColors.onPrimary
                                : AppColors.muted,
                            fontWeight: FontWeight.w800,
                          ),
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
                  style: AppText.of(context).caption.copyWith(
                    color: i <= currentStage
                        ? AppColors.textBrown
                        : AppColors.oak500,
                    fontWeight:
                        i == currentStage ? FontWeight.w800 : FontWeight.w500,
                    fontSize: context.sizes.f(11),
                  ),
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
