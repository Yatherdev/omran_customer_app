// كل مسارات التطبيق في مكان واحد: الراوتر نفسه (البوابة والمستمع)
// في app.dart، والمسارات هنا عشان الملف يفضل مقروء.
import 'package:go_router/go_router.dart';

import '../../core/legal/legal_localized.dart';
import '../../data/payment_repository.dart';
import '../../l10n/app_localizations.dart';
import '../features/account/account_hub_screen.dart';
import '../features/account/about_legal_screens.dart';
import '../features/account/complaint_screen.dart';
import '../features/account/warranties_screen.dart';
import '../features/account/account_details_screen.dart';
import '../features/account/change_password_screen.dart';
import '../features/account/language_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/account/receipts_screen.dart';
import '../features/auth/profile_screen.dart';
import '../features/auth/confirm_screen.dart';
import '../features/auth/forgot_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/reset_screen.dart';
import '../features/auth/success_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/home/home_shell.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/new_request/order_budget_screen.dart';
import '../features/new_request/room_answers_screen.dart';
import '../features/new_request/room_camera_screen.dart';
import '../features/new_request/room_flow_shell.dart';
import '../features/new_request/room_notes_screen.dart';
import '../features/new_request/room_picker_screen.dart';
import '../features/new_request/room_size_screen.dart';
import '../features/new_request/summary_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/chat/conversations_screen.dart';
import '../features/expert_notes/expert_notes_screen.dart';
import '../features/payment/payment_due_screen.dart';
import '../features/payment/receipt_screen.dart';
import '../features/payment/proof_screens.dart';
import '../features/payment/proof_review_screen.dart';
import '../features/payment/transfer_screen.dart';
import '../features/journey/order_contract_screen.dart';
import '../features/journey/order_production_screen.dart';
import '../features/journey/stage_detail_screen.dart';
import '../features/journey/order_review_screen.dart';
import '../features/quote/quote_approved_screen.dart';
import '../features/quote/quote_arrival_screen.dart';
import '../features/quote/quote_change_request_screen.dart';
import '../features/quote/quote_expired_screen.dart';
import '../features/quote/quote_offers_screen.dart';
import '../features/quote/quote_view_screen.dart';
import '../features/new_request/photo_notes_screen.dart';
import '../features/new_request/sent_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/requests/detail/quote_doc_resolver.dart';
import '../features/requests/detail/request_detail_screen.dart';
import '../features/requests/requests_screen.dart';

import 'app_nav.dart';

/// شاشة الدفع بتستقبل `next=approved&version=<id>` لما تكون جاية من اعتماد
/// عرض: بعد ما الإثبات يترفع وينجح بتكمّل على «تم اعتماد عرضك» بدل شاشة
/// المراجعة. غير كده بترجع null والسلوك القديم زي ما هو.
String? _afterUploadVersion(GoRouterState state) =>
    state.uri.queryParameters['next'] == 'approved'
        ? state.uri.queryParameters['version']
        : null;

/// كل مسارات التطبيق. الراوتر في app.dart بيستخدمها جوه GoRouter.
List<RouteBase> appRoutes() => [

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
        builder: (_, state) => SuccessScreen(email: state.extra as String?),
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
          // خطوة «الطراز والخامات»: النص الأول من أسئلة الأوضة.
          GoRoute(
            path: '/request/:id/room/:index/finish',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomAnswersScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
                step: RoomAnswersStep.finish,
              ),
            ),
          ),
          // خطوة «الاستخدام والأجهزة»: النص التاني من أسئلة الأوضة.
          GoRoute(
            path: '/request/:id/room/:index/usage',
            pageBuilder: (_, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: RoomAnswersScreen(
                requestId: state.pathParameters['id']!,
                index: safeIndexParam(state.pathParameters['index']),
                step: RoomAnswersStep.usage,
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
        ],
      ),
      // ملاحظات الأوضة وميعاد الشغل: بعد الأولويات والميزانية، فمش جوه
      // شِل الأوضة — الشِل مبيتقدرش ترجع تفتح فوق خطوة براه.
      GoRoute(
        path: '/request/:id/room/:index/notes',
        builder: (_, state) => RoomNotesScreen(
          requestId: state.pathParameters['id']!,
          index: safeIndexParam(state.pathParameters['index']),
        ),
      ),
      GoRoute(
        path: '/request/:id/budget',
        builder: (_, state) =>
            OrderBudgetScreen(requestId: state.pathParameters['id']!),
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
      // «عرض جديد بدل اللي قبله» اتشالت: السحب بين العروض بقى جوه صفحة
      // العرض نفسها. أي لينك قديم بيروح لصفحة العرض الحالية.
      GoRoute(
        path: '/request/:id/versions',
        redirect: (_, state) =>
            '/request/${state.pathParameters['id']}/quote-doc',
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
      // صفحة مرحلة واحدة: العميل بيدخلها من كارت المرحلة في التنفيذ.
      GoRoute(
        path: '/order/:id/stage/:key',
        builder: (_, state) => StageDetailScreen(
          requestId: state.pathParameters['id']!,
          stageKey: state.pathParameters['key']!,
        ),
      ),
      GoRoute(
        path: '/pay/:requestId/vodafone',
        builder: (_, state) => TransferInstructionsScreen(
          requestId: state.pathParameters['requestId']!,
          method: 'vodafone_cash',
          afterUploadVersion: _afterUploadVersion(state),
        ),
      ),
      GoRoute(
        path: '/pay/:requestId/instapay',
        builder: (_, state) => TransferInstructionsScreen(
          requestId: state.pathParameters['requestId']!,
          method: 'instapay',
          afterUploadVersion: _afterUploadVersion(state),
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
        path: '/account/receipts',
        builder: (_, __) => const ReceiptsScreen(),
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
      GoRoute(path: '/account/about', builder: (_, __) => const AboutScreen()),
      // الصفحات التلاتة بتاخد الوثيقة بلغة الواجهة، والعنوان من الترجمة.
      GoRoute(
        path: '/account/legal/replacement',
        builder: (context, __) {
          final l10n = AppLocalizations.of(context);
          return LegalScreen(
            title: l10n.replacementPolicy,
            doc: replacementWarrantyDocFor(l10n.localeName),
          );
        },
      ),
      GoRoute(
        path: '/account/legal/terms',
        builder: (context, __) {
          final l10n = AppLocalizations.of(context);
          return LegalScreen(
            title: l10n.termsAndConditions,
            kind: LegalKind.terms,
          );
        },
      ),
      GoRoute(
        path: '/account/legal/privacy',
        builder: (context, __) {
          final l10n = AppLocalizations.of(context);
          return LegalScreen(
            title: l10n.privacyPolicy,
            kind: LegalKind.privacy,
          );
        },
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
];
