import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_repository.dart';
import '../data/models.dart';
import 'features/account/account_hub_screen.dart';
import 'features/account/about_legal_screens.dart';
import 'features/account/complaint_screen.dart';
import 'features/account/favorites_screen.dart';
import 'features/account/notifications_screen.dart';
import 'features/account/warranties_screen.dart';
import 'features/account/account_details_screen.dart';
import 'features/account/addresses_screen.dart';
import 'features/account/language_screen.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth_v2/auth_intro.dart';
import 'features/auth_v2/confirm_screen.dart';
import 'features/auth_v2/forgot_screen.dart';
import 'features/auth_v2/login_screen.dart';
import 'features/auth_v2/reset_screen.dart';
import 'features/auth_v2/signup_screen.dart';
import 'features/home/home_shell.dart';
import 'features/request/catalog_screen.dart';
import 'features/request/category_screen.dart';
import 'features/request/color_detail_screen.dart';
import 'features/request/details_screen.dart';
import 'features/request/factory_screen.dart';
import 'features/request/guided_camera_screen.dart';
import 'features/request/photo_review_screen.dart';
import 'features/request/photo_slots_screen.dart';
import 'features/request/place_photos_screen.dart';
import 'features/chat/chat_screen.dart';
import 'features/chat/conversations_screen.dart';
import 'features/contract/contract_screen.dart';
import 'features/execution/alternatives_screen.dart';
import 'features/execution/booking_screen.dart';
import 'features/execution/change_request_screen.dart';
import 'features/execution/delivery_screen.dart';
import 'features/execution/payments_screen.dart';
import 'features/execution/production_screen.dart';
import 'features/expert_notes/expert_notes_screen.dart';
import 'features/quote/availability_screen.dart';
import 'features/quote/quote_screen.dart';
import 'features/payment_flow/proof_screens.dart';
import 'features/payment_flow/transfer_screen.dart';
import 'features/payment_flow/visit_confirmed_screen.dart';
import 'features/payment_flow/visit_screen.dart';
import 'features/journey/order_contract_screen.dart';
import 'features/journey/order_production_screen.dart';
import 'features/journey/order_receipt_screen.dart';
import 'features/journey/order_review_screen.dart';
import 'features/quote_doc/quote_document_screen.dart';
import 'features/request/sent_screen.dart';
import 'features/request/summary_screen.dart';
import 'features/requests/detail/quote_doc_resolver.dart';
import 'features/requests/detail/request_detail_screen.dart';
import 'features/requests/requests_screen.dart';
import 'theme/app_theme.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// App locale, seeded from the profile and persisted via savePreferences.
/// 'ar' is RTL, 'en' mirrors to LTR.
final localeProvider = StateProvider<Locale>((ref) {
  final profile = ref.watch(profileProvider).valueOrNull;
  final lang = profile?['language'] as String? ?? 'ar';
  return Locale(lang == 'en' ? 'en' : 'ar');
});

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
  ref.onDispose(() {
    sub.cancel();
    notifier.dispose();
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final onAuthFlow = loc.startsWith('/auth/');
      // Legal pages are static copy; the signup terms line links to them
      // before a session exists.
      final publicLegal = loc == '/account/legal/terms' ||
          loc == '/account/legal/privacy';
      if (!loggedIn && !onAuthFlow && !publicLegal) return '/auth/login';
      if (loggedIn && onAuthFlow) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/auth/login'),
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
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/categories', builder: (_, __) => const CategoryScreen()),
      // C19 request detail (status, rejection reason, resubmit).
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
      GoRoute(
        path: '/request/:id/photos',
        builder: (_, state) =>
            PhotoSlotsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/factory',
        builder: (_, state) =>
            FactoryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/catalog/:makerId',
        builder: (_, state) => CatalogScreen(
          requestId: state.pathParameters['id']!,
          manufacturerId: state.pathParameters['makerId']!,
        ),
      ),
      GoRoute(
        path: '/request/:id/color/:colorId',
        builder: (_, state) => ColorDetailScreen(
          requestId: state.pathParameters['id']!,
          color: state.extra as CatalogColor,
        ),
      ),
      GoRoute(
        path: '/request/:id/details',
        builder: (_, state) =>
            DetailsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/summary',
        builder: (_, state) =>
            SummaryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/sent',
        builder: (_, state) =>
            SentScreen(requestId: state.pathParameters['id']!),
      ),
      // C29 place photos (optional) -> C16 guided camera -> C17 review.
      GoRoute(
        path: '/request/:id/place-photos',
        builder: (_, state) =>
            PlacePhotosScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/guided-camera',
        builder: (_, state) =>
            GuidedCameraScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/review',
        builder: (_, state) =>
            PhotoReviewScreen(requestId: state.pathParameters['id']!),
      ),
      // C7 quote / C8 availability / C12 contract / C18 expert notes.
      GoRoute(
        path: '/request/:id/quote',
        builder: (_, state) =>
            QuoteScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/quote/availability',
        builder: (_, state) =>
            AvailabilityScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/contract',
        builder: (_, state) =>
            ContractScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/notes',
        builder: (_, state) =>
            ExpertNotesScreen(requestId: state.pathParameters['id']!),
      ),
      // Execution phase (C11/C13/C14/C15/C20/C21/C22).
      GoRoute(
        path: '/request/:id/production',
        builder: (_, state) =>
            ProductionScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/production/photos',
        builder: (_, state) =>
            ProductionPhotosScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/payments',
        builder: (_, state) =>
            PaymentsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/book',
        builder: (_, state) =>
            BookingScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/change',
        builder: (_, state) =>
            ChangeRequestScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/delivery',
        builder: (_, state) =>
            DeliveryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/alternatives',
        builder: (_, state) =>
            AlternativesScreen(requestId: state.pathParameters['id']!),
      ),
      // Quotation document + payment flow (spec omran-quotation-flow).
      GoRoute(
        path: '/quote/:versionId',
        builder: (_, state) =>
            QuoteDocumentScreen(versionId: state.pathParameters['versionId']!),
      ),
      // Order journey screens (spec omran-order-journey).
      GoRoute(
        path: '/order/:id/receipt',
        builder: (_, state) =>
            OrderReceiptScreen(requestId: state.pathParameters['id']!),
      ),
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
        builder: (_, state) =>
            ProofReviewScreen(requestId: state.pathParameters['requestId']!),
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
          code: state.uri.queryParameters['code'] ?? '',
          startIso: state.uri.queryParameters['start'] ?? '',
          endIso: state.uri.queryParameters['end'] ?? '',
        ),
      ),
      // C10 chat (conversations list is the bottom-bar tab).
      GoRoute(
        path: '/chat/:conversationId',
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['conversationId']!),
      ),
      // حسابي sub-pages (spec 12). Top-level so back returns to the tab.
      GoRoute(
        path: '/account/details',
        builder: (_, __) => const AccountDetailsScreen(),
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
        path: '/account/favorites',
        builder: (_, __) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/account/warranties',
        builder: (_, __) => const WarrantiesScreen(),
      ),
      GoRoute(
        path: '/account/notifications',
        builder: (_, __) => const NotificationsScreen(),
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
          headings: [
            'مدة الاستبدال',
            'حالة المنتج',
            'المنتجات المخصصة',
            'طريقة الطلب',
            'مصاريف النقل',
          ],
        ),
      ),
      GoRoute(
        path: '/account/legal/terms',
        builder: (_, __) => const LegalScreen(
          title: 'الشروط والأحكام',
          headings: [
            'استخدام التطبيق',
            'الأسعار والعروض',
            'الطلبات المخصصة',
            'التنفيذ والتوصيل',
            'المسؤولية',
          ],
        ),
      ),
      GoRoute(
        path: '/account/legal/privacy',
        builder: (_, __) => const LegalScreen(
          title: 'سياسة الخصوصية',
          headings: ['جمع البيانات', 'استخدام البيانات', 'مشاركة البيانات'],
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
});

class OmranCustomerApp extends ConsumerStatefulWidget {
  const OmranCustomerApp({super.key});

  @override
  ConsumerState<OmranCustomerApp> createState() => _OmranCustomerAppState();
}

class _OmranCustomerAppState extends ConsumerState<OmranCustomerApp> {
  // One boolean on the root state guards the once-per-process mark intro
  // (spec 5d). A static would survive a hot restart and replay it.
  bool _introDone = false;

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'عمران',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      locale: ref.watch(localeProvider),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final navigator = child ?? const SizedBox.shrink();
        if (_introDone) return navigator;
        return Stack(
          children: [
            navigator,
            Positioned.fill(
              child: AuthIntroOverlay(
                onFinished: () => setState(() => _introDone = true),
              ),
            ),
          ],
        );
      },
    );
  }
}
