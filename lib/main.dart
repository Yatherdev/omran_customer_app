import 'dart:async';
import 'dart:ui';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_error_reporter.dart';
import 'core/app_failure.dart';
import 'core/app_recovery.dart';
import 'core/env.dart';
import 'core/offline_status.dart';
import 'data/auth_repository.dart';
import 'presentation/app.dart';
import 'widgets/app_broken_view.dart';

Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  // بوابة الإعدادات قبل الزون: بناء من غير SUPABASE_URL و SUPABASE_ANON_KEY
  // لازم يقف بصوت عالي برسالة بتقول الناقص بالاسم. جوه الزون كان الخطأ
  // بيتسجل كخطأ async والتطبيق يقوم بشاشة فاضية، وده مش فشل واضح.
  Env.assertReleaseConfigured();
  // كل حاجة جوه زون محمي: أي خطأ async مش متوقع بيتسجل بدل ما يضيع.
  runZonedGuarded<void>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      _installErrorHandlers();
      await _start();
    },
    (Object error, StackTrace stack) {
      // خطأ async مش متوقع في أي مكان — بيتسجل ومش بيقفل التطبيق.
      AppErrorReporter.instance.report(
        screen: 'zone',
        operation: 'uncaught_async',
        error: error,
        stack: stack,
      );
    },
  );
}

/// فشل التهيئة قبل ما التطبيق يقوم: شاشة عربية بدل شاشة بيضا فاضية.
class _StartupFailedApp extends StatelessWidget {
  const _StartupFailedApp({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AppBrokenView(
        failure: failure,
        onRetry: onRetry,
        // قبل ما التطبيق يقوم مفيش شجرة تتعاد، فالزرين بيرجعوا يحاولوا
        // التشغيل من الأول.
        onRestart: onRetry,
      ),
    );
  }
}

bool _supabaseReady = false;

/// التهيئة + التشغيل. لو أي خطوة فشلت (سوبابيز، لينكات، غيره) بنقوم
/// التطبيق بشاشة خطأ عربية فيها «جرّب تاني» بيرجع يحاول من الأول، بدل
/// ما العميل يشوف شاشة بيضا ومفيش أي حاجة تحصل.
Future<void> _start() async {
  try {
    if (!_supabaseReady) {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        publishableKey: Env.supabaseAnonKey,
        // كل طلب بيمشي من هنا، فالعلامة «مفيش اتصال» بتتولّع وتطفي على
        // الطلبات نفسها مش على مؤقت.
        httpClient: OfflineAwareClient(),
      );
      _supabaseReady = true;
    }

    // Email confirmation / recovery links land here as omran://auth/* URIs.
    // They carry token_hash — verify it so signup/reset work without the
    // 6-digit screen. OAuth callbacks are handled by supabase_flutter itself.
    final appLinks = AppLinks();
    void handle(Uri? uri) {
      if (uri == null || uri.scheme != 'omran') return;
      final q = uri.queryParameters;
      final hash = q['token_hash'];
      final type = q['type'];
      if (hash == null || type == null) return;
      final repo = AuthRepository(Supabase.instance.client);
      if (type == 'signup' || type == 'email') {
        repo.verifyEmailLink(type: OtpType.signup, tokenHash: hash);
      } else if (type == 'recovery') {
        // رابط استعادة كلمة السر لازم يفتح شاشة الباسورد الجديد بعد التحقق.
        // المكان بيتسجل قبل التحقق عشان تغيير الجلسة يوصل للراوتر،
        // والراوتر بيقراه لما الجلسة تبقى جلسة استعادة.
        AppRecovery.pendingLocation = '/auth/reset';
        repo
            .verifyEmailLink(type: OtpType.recovery, tokenHash: hash)
            .then((bool ok) {
          if (!ok) AppRecovery.pendingLocation = null;
        }, onError: (Object _) {
          AppRecovery.pendingLocation = null;
        });
      }
    }

    final initial = await appLinks.getInitialLink();
    handle(initial);
    appLinks.uriLinkStream.listen(
      handle,
      onError: (Object error, StackTrace stack) {
        AppErrorReporter.instance.report(
          screen: 'main',
          operation: 'deep_link_stream',
          error: error,
          stack: stack,
        );
      },
    );

    runApp(const OmranRoot());
  } catch (error, stack) {
    final failure = AppErrorReporter.instance.report(
      screen: 'main',
      operation: 'startup',
      error: error,
      stack: stack,
      fatal: true,
    );
    runApp(_StartupFailedApp(failure: failure, onRetry: _start));
  }
}

/// بيمسك أخطاء فلاتر الثلاثة: خطأ بناء، خطأ غير متوقع على المنصة،
/// والشاشة الحمرا نفسها.
void _installErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    AppErrorReporter.instance.reportBuildError(details);
  };

  // بدل الشاشة الحمرا: شاشة عربية من هوية التطبيق فيها «جرّب تاني» و
  // «إعادة تشغيل الشاشة».
  ErrorWidget.builder =
      (FlutterErrorDetails details) => AppBrokenView.fromDetails(details);

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    AppErrorReporter.instance.report(
      screen: 'platform',
      operation: 'uncaught_platform',
      error: error,
      stack: stack,
    );
    // true معناها إننا مسكنا الخطأ ومنسيبوش التطبيق يقفل.
    return true;
  };
}

/// جذر التطبيق: بيعيد بناء الواجهة أو يصفّر البيانات حسب نوع التعافي
/// المطلوب من [AppRecovery]، من غير ما يرجّع العميل للسبراش.
class OmranRoot extends StatefulWidget {
  const OmranRoot({super.key});

  @override
  State<OmranRoot> createState() => _OmranRootState();
}

class _OmranRootState extends State<OmranRoot> {
  late int _uiEpoch;
  late int _dataEpoch;

  @override
  void initState() {
    super.initState();
    _uiEpoch = AppRecovery.uiEpoch.value;
    _dataEpoch = AppRecovery.dataEpoch.value;
    AppRecovery.uiEpoch.addListener(_onUiEpoch);
    AppRecovery.dataEpoch.addListener(_onDataEpoch);
  }

  void _onUiEpoch() {
    if (!mounted) return;
    setState(() => _uiEpoch = AppRecovery.uiEpoch.value);
  }

  void _onDataEpoch() {
    if (!mounted) return;
    setState(() => _dataEpoch = AppRecovery.dataEpoch.value);
  }

  @override
  void dispose() {
    AppRecovery.uiEpoch.removeListener(_onUiEpoch);
    AppRecovery.dataEpoch.removeListener(_onDataEpoch);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      // مفتاح البيانات: لما يتغير، كل الـ providers بتتبني من الأول وكل
      // شاشة بتعيد تحميل بياناتها.
      key: ValueKey<String>('omran-data-$_dataEpoch'),
      child: OmranCustomerApp(
        // مفتاح الواجهة: لما يتغير، الشجرة بتتبني من الأول والبيانات بتفضل.
        key: ValueKey<String>('omran-ui-$_uiEpoch'),
      ),
    );
  }
}
