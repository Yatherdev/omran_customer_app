import 'package:flutter/material.dart';
import 'home_notification_bell.dart';
import '../../../widgets/locale_fade.dart';
import '../../../widgets/language_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_error_reporter.dart';
import '../../../core/app_failure.dart';
import '../../../core/theme/theme.dart';
import '../../../data/auth_repository.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/bottom_nav.dart';
import '../new_request/journey_controller.dart';
import '../requests/requests_screen.dart' show myRequestsProvider;
import '../delivery/delivery_rating_moment.dart';
import '../../../data/delivery_repository.dart';
import 'home_current_request_card.dart';
import 'home_hint_card.dart';
import 'home_price_card.dart';
import 'home_sections_grid.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/screen_labels.dart';

/// Signed-in shell with the customer bottom bar.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tabs = [
      AppNavItem(label: l10n.home, icon: Icons.home_outlined),
      AppNavItem(label: l10n.myRequests, icon: Icons.assignment_outlined),
      AppNavItem(label: l10n.chats, icon: Icons.chat_bubble_outline),
      AppNavItem(label: l10n.account, icon: Icons.person_outline),
    ];
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => _onTap(context, i),
        items: tabs,
      ),
    );
  }
}

String _greeting(AppLocalizations l10n) {
  final h = DateTime.now().hour;
  if (h < 12) return l10n.goodMorning;
  if (h < 18) return l10n.goodEvening;
  return l10n.goodNight;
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

  /// دايلوج التسليم بيتحاول مرة واحدة في كل فتحة للتطبيق.
  bool _deliveryPromptTried = false;

  /// بيسأل القاعدة: فيه تسليم مستني تقييم؟ لو فيه، بيعلم إن الدايلوج اتشاف
  /// وبعدين يعرضه. التعليم قبل العرض عشان مايتكررش لو التطبيق اتقفل فجأة.
  Future<void> _maybePromptDeliveryRating() async {
    try {
      final pending = await ref.read(pendingDeliveryRatingProvider.future);
      if (pending == null || !mounted) return;
      await ref
          .read(deliveryRepositoryProvider)
          .markRatingPrompted(pending.deliveryId);
      if (!mounted) return;
      final rated = await showDeliveryRatingMoment(context, pending: pending);
      if (rated && mounted) {
        ref.invalidate(myRequestsProvider);
      }
    } catch (_) {
      // الدايلوج مش أساسي: لو القاعدة رفضت أو الشبكة وقعت، الصفحة تكمل.
    }
  }

  @override
  void initState() {
    super.initState();
    // أول قراءة للطلبات ممكن تكون وصلت قبل ما الشاشة تسمع، فالفحص الأول
    // بيتعمل بعد أول فريم، والباقي بييجي من الـlisten.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scheduleDeliveryPrompt(
        ref.read(myRequestsProvider).valueOrNull ?? const [],
      );
    });
  }

  /// دايلوج التسليم والتقييم: بيتحاول مرة واحدة بعد ما الطلبات توصل.
  void _scheduleDeliveryPrompt(List<Map<String, dynamic>> requests) {
    if (_deliveryPromptTried || requests.isEmpty) return;
    _deliveryPromptTried = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybePromptDeliveryRating();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?)?.trim() ?? '';
    final requestsAsync = ref.watch(myRequestsProvider);
    final requests = requestsAsync.valueOrNull ?? const [];

    // كل فشل تحميل بيتسجل بمكانه: الشاشة + العملية + الكود.
    // دايلوج التسليم والتقييم بيتبعت من هنا كمان، مش من جوه build: الـbuild
    // ممكن يتنادى أكتر من مرة، والقرار بيتاخد مرة واحدة بس.
    ref.listen(
      myRequestsProvider,
      (_, next) {
        final error = next.error;
        if (error != null) {
          AppErrorReporter.instance.report(
            screen: 'home_shell',
            operation: 'fetch_my_requests',
            error: error,
          );
        }
        _scheduleDeliveryPrompt(next.valueOrNull ?? const []);
      },
    );

    // Incomplete profile (name + phone + area) is gated by the router —
    // it sends the customer to /profile before any screen loads.

    // First live request = current work; drafts excluded.
    Map<String, dynamic>? current;
    for (final r in requests) {
      final status = r['status'] as String? ?? 'draft';
      final draft = r['draft'] as bool? ?? true;
      if (!draft &&
          status != 'draft' &&
          !const {'delivered', 'closed', 'cancelled'}.contains(status)) {
        current = r;
        break;
      }
    }

    return SafeArea(
      child: AppRefresh(
        onRefresh: () =>
            refreshAll(ref, <ProviderOrFamily>[myRequestsProvider]),
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          children: [
            Row(
              children: [
                Expanded(
                  // النص بيفتح مع حركة مفتاح اللغة بدل ما يتقفش على أول فريم.
                  child: LocaleFade(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(l10n),
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.muted),
                        ),
                        Text(
                          name.isEmpty ? l10n.welcome : name,
                          style: AppText.of(
                            context,
                          ).pageTitle.copyWith(color: AppColors.heading),
                        ),
                      ],
                    ),
                  ),
                ),
                const OmranLanguageSwitch(),
                const SizedBox(width: AppSpace.s8),
                const HomeNotificationBell(),
              ],
            ),
            const SizedBox(height: AppSpace.x4),

            // Big brand card first: know the cost.
            HomePriceCard(onStart: () => _startSingle(context, ref)),
            const SizedBox(height: AppSpace.x4),

            // كارت الحالة: رحلة الطلب لما يبقى فيه طلب، وكارت الهينت (منظر
            // بس، مش بيتضغط) لما ما يبقاش فيه.
            //
            // حالات التحميل والفشل: قبل كده كان فشل تحميل الطلبات بيطلع
            // كارت الهينت لعميل عنده طلب شغال، وده اللي كان بيخلي الشاشة
            // تبان مش في محلها.
            if (requestsAsync.isLoading && !requestsAsync.hasValue)
              const HomeRequestSkeleton()
            else if (requestsAsync.hasError)
              AppInlineError(
                failure: failureFrom(
                  requestsAsync.error!,
                  operation: 'fetch_my_requests',
                ),
                onRetry: () => ref.invalidate(myRequestsProvider),
              )
            else if (current != null)
              HomeCurrentRequestCard(request: current)
            else
              const HomeNoOrderHintCard(),
            const SizedBox(height: AppSpace.x4),

            // شبكة الأقسام: ستة أقسام بنفس كروت شاشة كل الأقسام، وكل كارت
            // بيبدأ طلب مفرد بالقسم بتاعه. «المزيد» تحتها بتكشّر الباقي.
            HomeSectionsGrid(expanded: _showAllSections),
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
                        _showAllSections ? l10n.less : l10n.more,
                        style: AppText.of(
                          context,
                        ).body.copyWith(color: AppColors.body),
                      ),
                      const SizedBox(width: AppSpace.x1),
                      // RTL: chevron_right بيرسم «<» ناحية الشمال، يعني في
                      // اتجاه التقدّم جوه سكشن «المزيد».
                      const Icon(
                        Icons.chevron_right,
                        size: AppIconSize.md,
                        color: AppColors.body,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.x4),

            Text(
              aboutTagline(l10n),
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.x2),
          ],
        ),
      ),
    );
  }
}
