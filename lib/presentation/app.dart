import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_bootstrap.dart';
import '../data/auth_repository.dart';
import '../data/request_repository.dart';
import '../state/full_furnishing_controller.dart';
import 'features/account/account_hub_screen.dart';
import 'features/account/about_legal_screens.dart';
import 'features/account/complaint_screen.dart';
import 'features/account/favorites_screen.dart';
import 'features/account/warranties_screen.dart';
import 'features/account/account_details_screen.dart';
import 'features/account/addresses_screen.dart';
import 'features/account/language_screen.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth_v2/confirm_screen.dart';
import 'features/auth_v2/forgot_screen.dart';
import 'features/auth_v2/login_screen.dart';
import 'features/auth_v2/reset_screen.dart';
import 'features/auth_v2/success_screen.dart';
import 'features/auth_v2/signup_screen.dart';
import 'features/home/home_shell.dart';
import 'features/request/category_screen.dart';
import 'features/request/details_screen.dart';
import 'features/request/door_swing_screen.dart';
import 'features/request/full/rooms_screen.dart' as full_rooms;
import 'features/request/full/room_questions_screen.dart'
    as full_room_questions;
import 'features/request/full/sections_review_screen.dart';
import 'features/request/materials_screen.dart';
import 'features/request/notes_screen.dart';
import 'features/request/order_budget_screen.dart';
import 'features/request/order_priorities_screen.dart';
import 'features/request/photo_slots_screen.dart';
import 'features/request/place_photos_screen.dart';
import 'features/request/review_edit_screen.dart';
import 'features/request/room_camera_screen.dart';
import 'features/request/room_flow_shell.dart';
import 'features/request/room_notes_screen.dart';
import 'features/request/room_picker_screen.dart';
import 'features/request/room_place_screen.dart';
import 'features/request/room_questions_screen.dart';
import 'features/request/room_size_screen.dart';
import 'features/request/summary_screen.dart';
import 'features/system/system_screens.dart';
import 'features/chat/chat_screen.dart';
import 'features/chat/conversations_screen.dart';
import 'features/execution/delivery_screen.dart';
import 'features/expert_notes/expert_notes_screen.dart';
import 'features/payment/proof_screens.dart';
import 'features/payment/transfer_screen.dart';
import 'features/payment/visit_confirmed_screen.dart';
import 'features/payment/visit_screen.dart';
import 'features/journey/order_contract_screen.dart';
import 'features/journey/order_production_screen.dart';
import 'features/journey/order_receipt_screen.dart';
import 'features/journey/order_review_screen.dart';
import 'features/journey/who_sees_screen.dart';
import 'features/quote_doc/quote_document_screen.dart';
import 'features/request/needs_screen.dart';
import 'features/request/photo_notes_screen.dart';
import 'features/request/rooms_screen.dart';
import 'features/request/sent_screen.dart';
import 'features/request/share_screen.dart';
import 'features/splash/splash_screen.dart';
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
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // The splash gates itself and navigates to '/' when done.
      if (loc == '/splash') return null;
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
        return '/home';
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
      // Journey v2 design-system flow: photos-first request flow.
      // Static 'new' segment must win over ':id' — declared first.
      GoRoute(
        path: '/request/new/photos',
        builder: (_, __) => const PhotoSlotsScreen(),
      ),
      GoRoute(
        path: '/request/:id/photo-notes',
        builder: (_, state) =>
            PhotoNotesScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/notes',
        builder: (_, state) =>
            NotesScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/section',
        builder: (_, state) =>
            CategoryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/rooms',
        builder: (_, state) =>
            RoomsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/place',
        builder: (_, state) =>
            PlacePhotosScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/fields',
        builder: (_, state) =>
            DetailsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/details',
        builder: (_, state) =>
            DetailsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/materials',
        builder: (_, state) =>
            MaterialsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/door-swing',
        builder: (_, state) =>
            DoorSwingScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/full/rooms',
        builder: (context, state) => full_rooms.FullRoomsScreen(
          onDone: () => context.push('/request/${state.pathParameters['id']}/full/room'),
          onBack: () => context.pop(),
        ),
      ),
      GoRoute(
        path: '/request/:id/full/room',
        builder: (context, state) {
          final editing = state.uri.queryParameters['room'];
          final roomId = editing ??
              ProviderScope.containerOf(context, listen: false)
                  .read(fullFurnishingProvider.notifier)
                  .nextUnfinishedRoom!
                  .id;
          return full_room_questions.RoomQuestionsScreen(
            roomId: roomId,
            onDone: () {
              if (editing != null) {
                context.pop();
                return;
              }
              final next = ProviderScope.containerOf(context, listen: false)
                  .read(fullFurnishingProvider.notifier)
                  .nextUnfinishedRoom;
              if (next == null) {
                context.push('/request/${state.pathParameters['id']}/full/review');
              } else {
                context.push('/request/${state.pathParameters['id']}/full/room');
              }
            },
          );
        },
      ),
      GoRoute(
        path: '/request/:id/full/review',
        builder: (context, state) => SectionsReviewScreen(
          requestId: state.pathParameters['id']!,
          onEdit: (roomId) => context.push(
            '/request/${state.pathParameters['id']}/full/room?room=$roomId',
          ),
          onContinue: () async {
            final draft = ProviderScope.containerOf(context, listen: false)
                .read(fullFurnishingProvider);
            await ProviderScope.containerOf(context, listen: false)
                .read(requestRepositoryProvider)
                .saveFullFurnishing(state.pathParameters['id']!, draft);
            if (context.mounted) {
              context.push('/request/${state.pathParameters['id']}/needs');
            }
          },
          onBack: () => context.pop(),
        ),
      ),
      GoRoute(
        path: '/request/:id/sections',
        builder: (context, state) => SectionsReviewScreen(
          requestId: state.pathParameters['id']!,
          onEdit: (roomId) => context.push(
            '/request/${state.pathParameters['id']}/full/room?room=$roomId',
          ),
          onContinue: () async {
            final container = ProviderScope.containerOf(context, listen: false);
            final draft = container.read(fullFurnishingProvider);
            if (draft.rooms.isNotEmpty) {
              await container.read(requestRepositoryProvider).saveFullFurnishing(
                    state.pathParameters['id']!,
                    draft,
                  );
            }
            if (context.mounted) {
              context.push('/request/${state.pathParameters['id']}/notes');
            }
          },
          onBack: () => context.pop(),
        ),
      ),
      GoRoute(
        path: '/request/:id/needs',
        builder: (_, state) =>
            NeedsScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/full-furnishing',
        builder: (_, __) => const RoomPickerScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            RoomFlowShell(state: state, child: child),
        routes: [
          GoRoute(
            path: '/request/:id/room/:index/camera',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomCameraScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/place',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomPlaceScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/questions',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomQuestionsScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/size',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomSizeScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ),
          GoRoute(
            path: '/request/:id/room/:index/notes',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomNotesScreen(
                requestId: state.pathParameters['id']!,
                index: int.parse(state.pathParameters['index']!),
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/request/:id/priorities',
        builder: (_, state) => OrderPrioritiesScreen(
          requestId: state.pathParameters['id']!,
        ),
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
        path: '/request/:id/who-sees',
        builder: (_, state) =>
            WhoSeesScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/tracking',
        builder: (_, state) =>
            RequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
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
      // Adding design photos to an existing draft (review «+»).
      GoRoute(
        path: '/request/:id/photos',
        builder: (_, state) => PhotoSlotsScreen(
          requestId: state.pathParameters['id'],
        ),
      ),
      // Journey v2 screen 8 «راجع طلبك» + per-row edit.
      GoRoute(
        path: '/request/:id/review',
        builder: (_, state) =>
            SummaryScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/request/:id/review-edit',
        builder: (_, state) {
          final extra = state.extra as Map<String, String>?;
          final q = state.uri.queryParameters;
          return ReviewEditScreen(
            requestId: state.pathParameters['id']!,
            fieldKey: extra?['fieldKey'] ?? q['fieldKey'] ?? '',
            label: extra?['label'] ?? q['label'] ?? '',
            value: extra?['value'] ?? q['value'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/request/:id/sent',
        builder: (_, state) =>
            SentScreen(requestId: state.pathParameters['id']!),
      ),
      // C7 quote / C8 availability / C12 contract / C18 expert notes.
      GoRoute(
        path: '/request/:id/notes',
        builder: (_, state) =>
            ExpertNotesScreen(requestId: state.pathParameters['id']!),
      ),
      // Execution phase (C11/C13/C14/C15/C20/C21/C22).
      GoRoute(
        path: '/request/:id/delivery',
        builder: (_, state) =>
            DeliveryScreen(requestId: state.pathParameters['id']!),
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
          bookingId: state.uri.queryParameters['id'] ?? '',
          dateIso: state.uri.queryParameters['date'] ?? '',
          timeHHmm: state.uri.queryParameters['time'] ?? '',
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
  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final boot = ref.watch(bootstrapConfigProvider);
    // While the config loads (or fails), let the app run normally — the gate
    // only blocks once we positively know maintenance/update is required.
    final gate = boot.valueOrNull;
    if (gate != null && gate.maintenanceMode) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MaintenanceScreen(message: gate.maintenanceMessage),
      );
    }
    if (gate != null && gate.updateRequired) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: UpdateRequiredScreen(
          onRetry: () => ref.invalidate(bootstrapConfigProvider),
        ),
      );
    }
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
    );
  }
}
