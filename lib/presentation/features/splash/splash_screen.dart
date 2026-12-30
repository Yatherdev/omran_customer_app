import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../data/auth_repository.dart';
import '../auth/widgets/auth_widgets.dart';
import '../../../core/theme/theme.dart';
import '../../../core/whats_new.dart';
import '../whats_new/whats_new_dialog.dart';

/// سبراش البداية: هو السبراش الوحيد. نافذة أندرويد الافتتاحية بترسم نفس
/// اللوك-أب بنفس المقاس وفي نفس المكان وبإيد واحدة، والشاشة دي بتكمّل
/// عليه، فالتسليم من النافذة للشاشة مش بيبان.
///
/// الحركة: مربّع الـR بيبدأ شبه شفاف ويفضح على ٤ ثواني، والحرف بيبان مع
/// فتح اللون. النافذة الافتتاحية بترسم **أول فريم** من الحركة دي بالظبط،
/// فالتسليم مش بيبان والحركة بتكمل من مكانها.
///
/// المدة: ٤ ثواني كحد أدنى، مش قطع. لو التطبيق لسه بيقوم بعد الأربعة،
/// الشاشة بتفضل لحد ما يبقى جاهز وبعدها بتسلّم — عمرها ما بتختفي على شاشة
/// نصّها مبني.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  /// مدة الحركة = أقصر مدة تفضل فيها الشاشة: الحركة بتخلص في نفس اللحظة
  /// اللي الشاشة مسموح لها تسيب فيها.
  static const int _minMs = 4000;

  /// سقف انتظار البروفايل: شبكة معلّقة ماينفعش تحبس العميل على السبراش
  /// للأبد. لو عدّى، بنكمّل والشاشات نفسها بتعرض حالتها.
  static const int _readyCapMs = 10000;

  /// مقاس اللوك-أب: ٢٤٢ نقطة بالظبط — نفس مقاس الـbitmap اللي نافذة
  /// أندرويد الافتتاحية بترسمه، على أي عرض شاشة. أي نسبة من عرض الشاشة
  /// كانت بتخلي المقاسين يختلفوا على التليفونات الضيقة.
  static const double _width = 242;

  bool _minDone = false;
  bool _ready = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: _minMs), () {
      if (!mounted) return;
      _minDone = true;
      unawaited(_leaveIfReady());
    });
    _prepare();
  }

  /// الشاشة اللي بعد السبراش لازم تبقى جاهزة قبل ما نسيب: فحص الجلسة،
  /// ولو فيه جلسة، البروفايل — عشان الراوتر مايبعتهوش لشاشة إكمال البيانات
  /// بعد ما السبراش اختفى.
  Future<void> _prepare() async {
    try {
      await ref.read(authStateProvider.future);
      if (ref.read(authRepositoryProvider).isSignedIn) {
        await ref.read(profileProvider.future).timeout(
              const Duration(milliseconds: _readyCapMs),
              onTimeout: () => null,
            );
      }
    } catch (_) {
      // أي فشل هنا مش بيمنع الدخول: الشاشات نفسها بتعرض أخطاءها.
    }
    if (!mounted) return;
    _ready = true;
    unawaited(_leaveIfReady());
  }

  /// الخروج من السبراش: «الجديد في النسخة» بييجي هنا، بعد ما الشاشة تبقى
  /// جاهزة وقبل أول شاشة، عشان يظهر فوق السبراش مش فوق شاشة العميل.
  Future<void> _leaveIfReady() async {
    if (!mounted || !_minDone || !_ready || _leaving) return;
    _leaving = true;
    await _maybeShowWhatsNew();
    if (!mounted) return;
    // '/' redirects to /home or /auth/login based on the session.
    context.go('/');
  }

  Future<void> _maybeShowWhatsNew() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final store = const WhatsNewStore();
      if (!await store.shouldShow(info.version)) return;
      final release = whatsNewFor(info.version);
      if (release == null) return;
      // بنسجل قبل العرض، زي دايلوج التقييم: لو التطبيق قفل في نص الدايلوج
      // مايتسألش تاني على نفس النسخة.
      await store.markSeen(info.version);
      if (!mounted) return;
      await showWhatsNewDialog(
        context,
        release: release,
        languageCode: Localizations.localeOf(context).languageCode,
      );
    } catch (_) {
      // أي فشل هنا مش بيمنع الدخول.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      body: const Center(
        // أول فريم من الحركة = اللي النافذة الافتتاحية سايباه، فمفيش
        // إعادة رسم للعلامة، والحركة بتكمل من غير أي وقفة.
        child: AuthLockup(width: _width, durationMs: _minMs),
      ),
    );
  }
}
