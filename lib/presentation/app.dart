import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error_reporter.dart';
import '../core/app_recovery.dart';
import '../data/app_bootstrap.dart';
import '../data/auth_repository.dart';
import 'system_screens.dart';
import '../widgets/refresh_on_resume.dart';
import '../core/theme/app_theme.dart' as token_theme;
import '../core/theme/responsive.dart';
import 'navigation/app_routes.dart';
import '../widgets/app_broken_view.dart';

/// لغة التطبيق: عربي دايماً.
///
/// التطبيق مفيهوش ترجمة إنجليزية (مفيش ARB ولا نصوص en)، فتحويل الواجهة لـen
/// كان بيقلب الاتجاه لـLTR ويسيب كل النصوص عربي — واجهة مكسورة. الخيار
/// الإنجليزي اتشال من شاشة اللغة، واللغة المحفوظة في البروفايل مابقتش بتغيّر
/// واجهة التطبيق. الترجمة الكاملة قرار في «محتاجة قرار».
final localeProvider = Provider<Locale>((ref) => const Locale('ar'));

final routerProvider = Provider<GoRouter>((ref) {
  // Rebuild-free auth gating: rebuild the router on every auth emission
  // duplicates the StatefulShellRoute's GlobalKey. Instead listen for
  // changes and refresh redirects via a ValueNotifier.
  final authRepo = ref.watch(authRepositoryProvider);
  var loggedIn = authRepo.isSignedIn;
  final notifier = ValueNotifier(0);
  final sub = authRepo.authStates.listen((_) {
    loggedIn = authRepo.isSignedIn;
    notifier.value++;
  });
  // البروفايل الناقص (اسم/تليفون/عنوان) بيودّي /profile من الراوتر نفسه —
  // مصدر واحد للقاعدة، مش تبقى متكررة في كل شاشة.
  var profileReady = false;
  var profileComplete = false;
  ref.listen(profileProvider, (_, next) {
    next.when(
      data: (p) {
        profileReady = true;
        final name = (p?['full_name'] as String?)?.trim() ?? '';
        final phone = (p?['phone'] as String?)?.trim() ?? '';
        final area = (p?['area'] as String?)?.trim() ?? '';
        profileComplete =
            name.isNotEmpty && phone.isNotEmpty && area.isNotEmpty;
        notifier.value++;
      },
      error: (_, __) {
        // فشل الجلب ميمنعش العميل: نسيبه يعدّي عشان مايدخلش في لوب
        // تحويل، والشاشة نفسها بتعرض الخطأ.
        profileReady = true;
        profileComplete = true;
        notifier.value++;
      },
      loading: () {},
    );
  }, fireImmediately: true);
  ref.onDispose(() {
    sub.cancel();
    notifier.dispose();
  });

  // مفتاح الـ Navigator جوه الـ provider: لو الراوتر اتبنى تاني ومفتاح واحد
  // مشترك فضل عالق في الشجرة القديمة، الاتنين بيستخدموا نفس الـ GlobalKey
  // وبيحصل assertion في navigator.dart. كل نسخة راوتر ليها مفتاحها.
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    // لو التطبيق جاي من «إعادة تشغيل الشاشة» بنرجع لنفس المكان على طول،
    // من غير ما العميل يشوف السبراش. غير كده بنبدأ من السبراش: سبراش
    // الأندرويد بيرسم نفس اللوك-أب بنفس المقاس، وسبراش فلاتر بيكمّل
    // الريلڤيل من نفس اللحظة — فمفيش سبراشين ورا بعض.
    initialLocation: AppRecovery.takePendingLocation() ?? '/splash',
    refreshListenable: notifier,
    // مسار مش معروف: صفحة عربية بدل صفحة الخطأ الافتراضية بتاعة الراوتر.
    errorBuilder: (BuildContext context, GoRouterState state) =>
        AppRouteNotFoundPage(
          location: state.uri.toString(),
          onHome: () => context.go('/home'),
        ),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // السبراش هو اللي بيودّي لوجهته بنفسه لما يخلص.
      if (loc == '/splash') return null;
      // رابط استعادة كلمة السر: بعد التحقق من الرابط بنودّي العميل على
      // شاشة الباسورد الجديد مرة واحدة، بدل ما الجلسة الجديدة تودّيه للرئيسية.
      if (loggedIn &&
          AuthRepository.recoverySessionActive &&
          AppRecovery.pendingLocation == '/auth/reset') {
        AppRecovery.takePendingLocation();
        if (loc != '/auth/reset') return '/auth/reset';
      }
      final onAuthFlow = loc.startsWith('/auth/');
      // Legal pages are static copy; the signup terms line links to them
      // before a session exists.
      final publicLegal =
          loc == '/account/legal/terms' || loc == '/account/legal/privacy';
      if (!loggedIn && !onAuthFlow && !publicLegal) return '/auth/login';
      if (loggedIn &&
          onAuthFlow &&
          !(loc == '/auth/reset' && AuthRepository.recoverySessionActive) &&
          loc != '/auth/success') {
        return profileReady && !profileComplete ? '/profile' : '/home';
      }
      // بروفايل ناقص = ممنوع أي مكان تاني غير شاشة إكمال البيانات.
      if (loggedIn && profileReady && !profileComplete && loc != '/profile') {
        return '/profile';
      }
      return null;
    },
    routes: appRoutes(),

  );

  // كل تنقّل بيتسجل: آخر مكان في التطبيق (للتعافي) واسم الشاشة في سجل
  // الأخطاء، عشان أي خطأ يبان بمكانه.
  router.routerDelegate.addListener(() {
    final location = router.routerDelegate.currentConfiguration.uri.toString();
    AppRecovery.noteLocation(location);
    AppErrorReporter.instance.enterScreen(location);
  });

  return router;
});

class OmranCustomerApp extends ConsumerStatefulWidget {
  const OmranCustomerApp({super.key});

  @override
  ConsumerState<OmranCustomerApp> createState() => _OmranCustomerAppState();
}

class _OmranCustomerAppState extends ConsumerState<OmranCustomerApp> {
  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final boot = ref.watch(bootstrapConfigProvider);
    // While the config loads (or fails), let the app run normally — the gate
    // only blocks once we positively know maintenance/update is required.
    final gate = boot.valueOrNull;
    final sizes = Sizes.fromView(context);
    if (gate != null && gate.maintenanceMode) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: token_theme.buildAppTheme(sizes),
        home: MaintenanceScreen(message: gate.maintenanceMessage),
      );
    }
    if (gate != null && gate.updateRequired) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: token_theme.buildAppTheme(sizes),
        home: UpdateRequiredScreen(
          onRetry: () => ref.invalidate(bootstrapConfigProvider),
        ),
      );
    }
    return MaterialApp.router(
      title: 'عمران',
      debugShowCheckedModeBanner: false,
      theme: token_theme.buildAppTheme(sizes),
      routerConfig: router,
      locale: ref.watch(localeProvider),
      // عربي بس: مفيش نصوص إنجليزية في التطبيق، فدعم en كان بيسمح بواجهة
      // LTR من غير ترجمة.
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // تكبير خط النظام بيتطبق فوق مقاسات التصميم، والارتفاعات الثابتة
      // (الهيدر، الشرايط، الكروت) مابتستحملش تكبير كبير. بنسمح لحد ١.٣
      // وبعدها بنثبّت: اللي محتاج نص أكبر بيكبره، والشاشة ماتتكسرش.
      builder: (context, child) => RefreshOnResume(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: child!,
        ),
      ),
    );
  }
}
