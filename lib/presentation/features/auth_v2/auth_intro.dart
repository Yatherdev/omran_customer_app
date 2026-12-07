import 'package:flutter/material.dart';

import 'auth_ui.dart';

/// The once-per-process intro: the mark draws itself on cold start, calmly,
/// then stays still (spec 5). The shipped Lottie JSON is not in the repo, so
/// this is the spec-5d fallback: one controller driving the same CustomPainter
/// with the same frame numbers and curves. It is not a different animation.
///
/// - IgnorePointer + translucent Listener: a tap anywhere ends it instantly
///   and still reaches the control underneath.
/// - Reduce Motion / disableAnimations: settled frame at once, no delay.
/// - Backgrounded mid-play: it ends; it never resumes.
class AuthIntroOverlay extends StatefulWidget {
  const AuthIntroOverlay({super.key, required this.onFinished, this.size = 96});

  final VoidCallback onFinished;
  final double size;

  @override
  State<AuthIntroOverlay> createState() => _AuthIntroOverlayState();
}

class _AuthIntroOverlayState extends State<AuthIntroOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ctrl;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _finish();
      } else {
        _ctrl.forward().whenComplete(_finish);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // backgrounded mid-animation: it ends, never resumes (5e)
    if (state != AppLifecycleState.resumed &&
        _ctrl.status == AnimationStatus.forward) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _ctrl.stop();
    widget.onFinished();
  }

  void _skip() {
    if (_done) return;
    _ctrl.value = 1;
    _finish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _skip(),
      child: IgnorePointer(
        // The mark sits at the top of the body like the auth screens draw it
        // (~19% from the top on the 390x844 reference frame).
        child: Align(
          alignment: const Alignment(0, -0.62),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => OmranMark(
              size: widget.size,
              progress: _ctrl.value,
            ),
          ),
        ),
      ),
    );
  }
}
