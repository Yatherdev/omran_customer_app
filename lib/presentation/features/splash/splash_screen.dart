import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../auth/widgets/auth_widgets.dart';
import '../../../core/theme/theme.dart';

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

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: _minMs), () {
      if (!mounted) return;
      _minDone = true;
      _leaveIfReady();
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
    _leaveIfReady();
  }

  void _leaveIfReady() {
    if (!mounted || !_minDone || !_ready) return;
    // '/' redirects to /home or /auth/login based on the session.
    context.go('/');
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
