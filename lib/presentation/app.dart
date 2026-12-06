import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_repository.dart';
import '../data/models.dart';
import 'features/auth/email_screen.dart';
import 'features/auth/otp_screen.dart';
import 'features/auth/phone_screen.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth/welcome_screen.dart';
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
import 'features/expert_notes/expert_notes_screen.dart';
import 'features/quote/availability_screen.dart';
import 'features/quote/quote_screen.dart';
import 'features/request/sent_screen.dart';
import 'features/request/summary_screen.dart';
import 'features/requests/request_detail_screen.dart';
import 'features/requests/requests_screen.dart';
import 'theme/app_theme.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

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
      final onAuthFlow =
          loc == '/' ||
          loc == '/welcome' ||
          loc == '/phone' ||
          loc == '/email' ||
          loc == '/otp';
      if (!loggedIn && !onAuthFlow) return '/welcome';
      if (loggedIn && onAuthFlow) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/welcome'),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/phone', builder: (_, __) => const PhoneScreen()),
      GoRoute(path: '/email', builder: (_, __) => const EmailScreen()),
      GoRoute(
        path: '/otp',
        builder: (_, state) =>
            OtpScreen(phone: state.extra as String? ?? ''),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/categories', builder: (_, __) => const CategoryScreen()),
      // C19 request detail (status, rejection reason, resubmit).
      GoRoute(
        path: '/request/:id',
        builder: (_, state) =>
            RequestDetailScreen(requestId: state.pathParameters['id']!),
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
      // C10 chat (conversations list is the bottom-bar tab).
      GoRoute(
        path: '/chat/:conversationId',
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['conversationId']!),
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
                builder: (_, __) =>
                    const _PlaceholderPage(title: 'حسابي'),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('قريباً')),
    );
  }
}

class OmranCustomerApp extends ConsumerWidget {
  const OmranCustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'عمران',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
