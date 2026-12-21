import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../auth_v2/widgets/auth_widgets.dart';
import '../../../core/theme/theme.dart';

/// Cold-start splash: the lockup reveal plays while the session check
/// resolves. The splash ends when both are done, whichever is later — never
/// held past the session check by more than the reveal itself.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  // Single source for the reveal length: the lockup animation and the
  // minimum on-screen time are the same number.
  static const int _revealMs = 1500;

  bool _revealDone = false;
  bool _sessionDone = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: _revealMs), () {
      if (!mounted) return;
      _revealDone = true;
      _leaveIfReady();
    });
    // The first auth-state emission is the session check.
    ref.read(authStateProvider.future).then((_) {
      _sessionDone = true;
      _leaveIfReady();
    }, onError: (_) {
      _sessionDone = true;
      _leaveIfReady();
    });
  }

  void _leaveIfReady() {
    if (!mounted || !_revealDone || !_sessionDone) return;
    // '/' redirects to /home or /auth/login based on the session.
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: AppColors.page,
      body: Center(
        child: AuthLockup(width: width * 0.62, durationMs: _revealMs),
      ),
    );
  }
}
