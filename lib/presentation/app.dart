import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/app_error_reporter.dart';
import '../core/app_recovery.dart';
import '../core/legal/legal_privacy.dart';
import '../core/legal/legal_replacement_warranty.dart';
import '../core/legal/legal_terms.dart';
import '../data/app_bootstrap.dart';
import '../data/auth_repository.dart';
import '../data/payment_repository.dart';
import 'features/account/account_hub_screen.dart';
import 'features/account/about_legal_screens.dart';
import 'features/account/complaint_screen.dart';
import 'features/account/warranties_screen.dart';
import 'features/account/account_details_screen.dart';
import 'features/account/change_password_screen.dart';
import 'features/account/addresses_screen.dart';
import 'features/account/language_screen.dart';
import 'features/finance/finance_screen.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth_v2/confirm_screen.dart';
import 'features/auth_v2/forgot_screen.dart';
import 'features/auth_v2/login_screen.dart';
import 'features/auth_v2/reset_screen.dart';
import 'features/auth_v2/success_screen.dart';
import 'features/auth_v2/signup_screen.dart';
import 'features/home/home_shell.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/request/order_budget_screen.dart';
import 'features/request/room_camera_screen.dart';
import 'features/request/room_flow_shell.dart';
import 'features/request/room_materials_screen.dart';
import 'features/request/room_notes_screen.dart';
import 'features/request/room_picker_screen.dart';
import 'features/request/room_place_screen.dart';
import 'features/request/room_questions_screen.dart';
import 'features/request/room_size_screen.dart';
import 'features/request/single_sections_screen.dart';
import 'features/request/summary_screen.dart';
import 'features/system/system_screens.dart';
import 'features/chat/chat_screen.dart';
import 'features/chat/conversations_screen.dart';
import 'features/execution/delivery_screen.dart';
import 'features/expert_notes/expert_notes_screen.dart';
import 'features/payment/payment_due_screen.dart';
import 'features/payment/receipt_screen.dart';
import 'features/payment/proof_screens.dart';
import 'features/payment/transfer_screen.dart';
import 'features/payment/visit_confirmed_screen.dart';
import 'features/payment/visit_screen.dart';
import 'features/journey/order_contract_screen.dart';
import 'features/journey/order_production_screen.dart';
import 'features/journey/order_review_screen.dart';
import 'features/quote_doc/quote_approved_screen.dart';
import 'features/quote_doc/quote_arrival_screen.dart';
import 'features/quote_doc/quote_change_request_screen.dart';
import 'features/quote_doc/quote_expired_screen.dart';
import 'features/quote_doc/quote_new_version_screen.dart';
import 'features/quote_doc/quote_offers_screen.dart';
import 'features/quote_doc/quote_view_screen.dart';
import 'features/request/photo_notes_screen.dart';
import 'features/request/sent_screen.dart';
import 'features/request/share_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/requests/detail/quote_doc_resolver.dart';
import 'features/requests/detail/request_detail_screen.dart';
import 'features/requests/requests_screen.dart';
import '../core/theme/app_theme.dart' as token_theme;
import '../core/theme/responsive.dart';
import 'navigation/app_nav.dart';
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
    // من غير ما العميل يشوف السبراش تاني. غير كده بنبدأ من السبراش.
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
      // The splash gates itself and navigates to '/' when done.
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
      final publicLegal = loc == '/account/legal/terms' ||
          loc == '/account/legal/privacy';
      if (!loggedIn && !onAuthFlow && !publicLegal) return '/auth/login';
      if (loggedIn &&
          onAuthFlow &&
          !(loc == '/auth/reset' && AuthRepository.recoverySessionActive) &&
          loc != '/auth/success') {
        return profileReady && !profileComplete ? '/profile' : '/home';
      }
      // بروفايل ناقص = ممنوع أي مكان تاني غير شاشة إكمال البيانات.
      if (loggedIn &&
          profileReady &&
          !profileComplete &&
          loc != '/profile') {
        return '/profile';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/auth/login'),
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/auth/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/auth/signup',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return SignupScreen(
            initialEmail: extra?['email'] as String?,
            initialName: extra?['name'] as String?,
          );
        },
      ),
      GoRoute(path: '/auth/forgot', builder: (_, __) => const ForgotScreen()),
      GoRoute(
        path: '/auth/confirm',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return ConfirmScreen(
            email: extra['email'] as String? ?? '',
            name: extra['name'] as String?,
          );
        },
      ),
      GoRoute(path: '/auth/reset', builder: (_, __) => const ResetScreen()),
      GoRoute(
        path: '/auth/success',
        builder: (_, state) =>
            SuccessScreen(email: state.extra as String?),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      // Unified room journey. «ابدأ طلب جديد» بيفتح اختيار
      // الأوضة الأول (/new/rooms)، والكاميرا بعدها على /request/:id/room/:index/camera.
      // Static 'new' segment must win over ':id' — declared first.
      GoRoute(
        path: '/request/new/rooms',
        builder: (_, __) => const RoomPickerScreen(),
      ),
      // المسار القديم لملاحظات الصور: بقى خطوة لكل أوضة، فالقديم
      // بيتحوّل على أوضة ٠ عشان أي لينك قديم أو deep link ما يقعش.
      GoRoute(
        path: '/request/:id/photo-notes',
        redirect: (_, state) =>
            '/request/${state.pathParameters['id']}/room/0/photo-notes',
      ),
      // نفس شاشة اختيار الأوض، بس بمعرّف الطلب من المسار، عشان ترجّع
      // الاختيار المحفوظ من الطلب نفسه، مش من ذاكرة التطبيق.
      GoRoute(
        path: '/request/:id/rooms',
        builder: (_, state) =>
            RoomPickerScreen(requestId: state.pathParameters['id']),
      ),
      // أقسام الطلب المفرد: كل كارت بيبدأ طلب single بالقسم المختار.
      GoRoute(
        path: '/sections',
        builder: (_, __) => const SingleSectionsScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            RoomFlowShell(state: state, child: child),
        routes: [
          GoRoute(
            path: '/request/:id/room/:index/camera',
            pageBuilder: (_, state) {
              // «new» = لسه مفيش مسودة — أول رفع بيعملها.
              final id = state.pathParameters['id'];
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: RoomCameraScreen(
                  requestId: id == 'new' ? null : id,
                  index: safeIndexParam(state.pathParameters['index']),
                ),
              );
            },
          ),
          GoRoute(
            path: '/request/:id/room/:index/photo-notes',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: PhotoNotesScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/place',
            pageBuilder: (_, state) {
              final id = state.pathParameters['id'];
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: RoomPlaceScreen(
                  requestId: id == 'new' ? null : id,
                  index: safeIndexParam(state.pathParameters['index']),
                ),
              );
            },
          ),
          GoRoute(
            path: '/request/:id/room/:index/questions',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomQuestionsScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/materials',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomMaterialsScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/size',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomSizeScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/notes',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomNotesScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/request/:id/budget',
        builder: (_, state) => OrderBudgetScreen(
          requestId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/request/:id/share',
        builder: (_, state) =>
            ShareScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/tracking',
        builder: (_, state) =>
            RequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
      // Request detail (status, rejection reason, resubmit).
      GoRoute(
        path: '/request/:id',
        builder: (_, state) =>
            RequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/quote-doc',
        builder: (_, state) =>
            QuoteDocResolver(requestId: state.pathParameters['id']!),
      ),
      // «راجع طلبك» + per-row edit.
      GoRoute(
        path: '/request/:id/review',
        builder: (_, state) =>
            SummaryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/sent',
        builder: (_, state) =>
            SentScreen(requestId: state.pathParameters['id']!),
      ),
      // Expert notes: numbered pins on the customer's photos + replies.
      GoRoute(
        path: '/request/:id/expert-notes',
        builder: (_, state) =>
            ExpertNotesScreen(requestId: state.pathParameters['id']!),
      ),
      // Execution phase.
      GoRoute(
        path: '/request/:id/delivery',
        builder: (_, state) =>
            DeliveryScreen(requestId: state.pathParameters['id']!),
      ),
      // دفعات الطلب، صفحة لكل طلب، مش صفحة عامة مجمّعة.
      GoRoute(
        path: '/request/:id/payments',
        builder: (_, state) =>
            PaymentDueScreen(requestId: state.pathParameters['id']!),
      ),
      // Quotation document + payment flow.
      GoRoute(
        path: '/quote/:versionId',
        builder: (_, state) =>
            QuoteViewScreen(versionId: state.pathParameters['versionId']!),
      ),
      // شاشات دورة حياة العرض: الاستلام، الانتهاء، طلب التعديل، الاعتماد،
      // ومقارنة النسخ.
      GoRoute(
        path: '/quote/:versionId/expired',
        builder: (_, state) =>
            QuoteExpiredScreen(versionId: state.pathParameters['versionId']!),
      ),
      GoRoute(
        path: '/quote/:versionId/change',
        builder: (_, state) => QuoteChangeRequestScreen(
          versionId: state.pathParameters['versionId']!,
        ),
      ),
      GoRoute(
        path: '/quote/:versionId/approved',
        builder: (_, state) => QuoteApprovedScreen(
          versionId: state.pathParameters['versionId']!,
          result: state.extra is SubmitOrderResult
              ? state.extra as SubmitOrderResult
              : null,
        ),
      ),
      GoRoute(
        path: '/request/:id/quote-ready',
        builder: (_, state) =>
            QuoteArrivalScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/versions',
        builder: (_, state) =>
            QuoteNewVersionScreen(requestId: state.pathParameters['id']!),
      ),
      // قايمة عروض الطلب — صف لكل أوضة. أوضة واحدة مابتعديش من هنا.
      GoRoute(
        path: '/request/:id/quotes',
        builder: (_, state) =>
            QuoteOffersScreen(requestId: state.pathParameters['id']!),
      ),
      // Order journey screens.
      GoRoute(
        path: '/order/:id/review',
        builder: (_, state) =>
            OrderReviewScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id/contract',
        builder: (_, state) =>
            OrderContractScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id/production',
        builder: (_, state) =>
            OrderProductionScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/pay/:requestId/vodafone',
        builder: (_, state) => TransferInstructionsScreen(
          requestId: state.pathParameters['requestId']!,
          method: 'vodafone_cash',
        ),
      ),
      GoRoute(
        path: '/pay/:requestId/instapay',
        builder: (_, state) => TransferInstructionsScreen(
          requestId: state.pathParameters['requestId']!,
          method: 'instapay',
        ),
      ),
      GoRoute(
        path: '/pay/:requestId/proof',
        builder: (_, state) => PaymentProofScreen(
          requestId: state.pathParameters['requestId']!,
          paymentId: state.uri.queryParameters['payment'] ?? '',
        ),
      ),
      GoRoute(
        path: '/pay/:requestId/review',
        builder: (_, state) => ProofReviewScreen(
          requestId: state.pathParameters['requestId']!,
          // رقم الدفعة اللي اترفع إثباتها — الشاشة بتعرض دفعتها هي،
          // مش المقدم دايماً.
          paymentId: state.uri.queryParameters['payment'] ?? '',
        ),
      ),
      GoRoute(
        path: '/visit/:requestId',
        builder: (_, state) =>
            WorkshopVisitScreen(requestId: state.pathParameters['requestId']!),
      ),
      GoRoute(
        path: '/visit/:requestId/done',
        builder: (_, state) => VisitConfirmedScreen(
          requestId: state.pathParameters['requestId']!,
          bookingId: state.uri.queryParameters['id'] ?? '',
          dateIso: state.uri.queryParameters['date'] ?? '',
          timeHHmm: state.uri.queryParameters['time'] ?? '',
        ),
      ),
      // Chat (conversations list is the bottom-bar tab).
      GoRoute(
        path: '/chat/:conversationId',
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['conversationId']!),
      ),
      // حسابي sub-pages. Top-level so back returns to the tab.
      GoRoute(
        path: '/account/details',
        builder: (_, __) => const AccountDetailsScreen(),
      ),
      GoRoute(
        path: '/account/password',
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/account/addresses',
        builder: (_, __) => const AddressesScreen(),
      ),
      GoRoute(
        path: '/account/language',
        builder: (_, __) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/account/warranties',
        builder: (_, __) => const WarrantiesScreen(),
      ),
      GoRoute(
        path: '/account/finance',
        builder: (_, __) => const FinanceScreen(),
      ),
      GoRoute(
        path: '/payment/:paymentId/receipt',
        builder: (_, state) =>
            ReceiptScreen(paymentId: state.pathParameters['paymentId']!),
      ),
      GoRoute(
        path: '/account/complaint',
        builder: (_, state) => ComplaintScreen(
          initialKind: state.uri.queryParameters['kind'],
          requestId: state.uri.queryParameters['request'],
        ),
      ),
      GoRoute(
        path: '/account/about',
        builder: (_, __) => const AboutScreen(),
      ),
      GoRoute(
        path: '/account/legal/replacement',
        builder: (_, __) => const LegalScreen(
          title: 'سياسة الاستبدال',
          doc: legalReplacementWarrantyDoc,
        ),
      ),
      GoRoute(
        path: '/account/legal/terms',
        builder: (_, __) => const LegalScreen(
          title: 'الشروط والأحكام',
          doc: legalTermsDoc,
        ),
      ),
      GoRoute(
        path: '/account/legal/privacy',
        builder: (_, __) => const LegalScreen(
          title: 'سياسة الخصوصية',
          doc: legalPrivacyDoc,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/requests',
                builder: (_, __) => const RequestsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chat',
                builder: (_, __) => const ConversationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (_, __) => const AccountHubScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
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
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: child!,
      ),
    );
  }
}
