import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/auth_strings.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';

import '../auth_ui.dart';


/// The approved lockup reveal: the orange tile fades in behind the ink
/// wordmark while the white R stays put. The widget box is exactly the
/// 986:426 viewBox at [width]; height follows the ratio.
///
/// The tile opacity is the only animated value: it starts at 0.08 and eases
/// to 1.0 once per appearance (never loops, never restarts on rebuild).
/// Reduce Motion / [reveal] false renders the settled frame immediately.
class AuthLockup extends StatefulWidget {
  const AuthLockup({
    super.key,
    this.width = 232,
    this.reveal = true,
    this.durationMs = 1500,
  });

  final double width;
  final bool reveal;
  final int durationMs;

  @override
  State<AuthLockup> createState() => _AuthLockupState();
}

class _AuthLockupState extends State<AuthLockup>
    with SingleTickerProviderStateMixin {
  static const Color _tileColor = Color(0xFFC8742C);

  // The orange tile sits centred on the R glyph. The R's bounds inside the
  // approved viewBox '107 130 986 426' are x 561.68-656.99, y 301.55-429;
  // its centre is (609.34, 365.28), i.e. (0.5096, 0.5523) of the viewBox.
  // The tile keeps the 145x171 size of the rect it replaces.
  static const double _rCx = (609.34 - 107) / 986;
  static const double _rCy = (365.28 - 130) / 426;
  static const double _tileWidth = 145 / 986;
  static const double _tileHeight = 171 / 426;
  static const double _tileLeft = _rCx - _tileWidth / 2;
  static const double _tileTop = _rCy - _tileHeight / 2;

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.durationMs),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.reveal || MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double h = widget.width * 426 / 986;
    // Center keeps the box at [width] even inside stretch columns — without
    // it tight cross-axis constraints would blow the lockup up to full width.
    return Center(
      child: SizedBox(
        width: widget.width,
        height: h,
        child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned(
              left: widget.width * _tileLeft,
              top: h * _tileTop,
              width: widget.width * _tileWidth,
              height: h * _tileHeight,
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  final t = Curves.easeOutSine.transform(_ctrl.value);
                  return Opacity(
                    opacity: 0.08 + 0.92 * t,
                    child: const ColoredBox(color: _tileColor),
                  );
                },
              ),
            ),
            SvgPicture.asset(
              AuthAssets.lockupLightNor,
              fit: BoxFit.fill,
            ),
            SvgPicture.asset(
              AuthAssets.lockupLightR,
              fit: BoxFit.fill,
              colorFilter: const ColorFilter.mode(
                Color(0xFFFFFFFF),
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// Headline block: line 1 ink, line 2 accent, 40x4 bar, quiet subtitle.
class AuthHeadline extends StatelessWidget {
  const AuthHeadline({
    super.key,
    required this.firstLine,
    required this.secondLine,
    this.subtitle,
    this.centered = false,
  });

  final String firstLine;
  final String secondLine;
  final String? subtitle;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          firstLine,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: AppText.authHeadline,
        ),
        const SizedBox(height: AuthDims.headlineLineGap),
        Text(
          secondLine,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: AppText.authHeadline.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: AuthDims.gapAfterHeadline),
        Container(
          width: AuthDims.titleBarWidth,
          height: AuthDims.titleBarHeight,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AuthDims.titleBarRadius),
          ),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AuthDims.gapAfterBar),
          Text(
            subtitle!,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: AppText.authSubtitle,
          ),
        ],
      ],
    );
  }
}

/// Two centred tagline lines under the lockup (login + signup only).
class AuthTagline extends StatelessWidget {
  const AuthTagline({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          AuthStrings.taglineLine1,
          textAlign: TextAlign.center,
          style: AppText.authTagline,
        ),
        const SizedBox(height: AuthDims.taglineLineGap),
        Text(
          AuthStrings.taglineLine2,
          textAlign: TextAlign.center,
          style: AppText.authTaglineSub,
        ),
      ],
    );
  }
}

/// Toast per spec 6a1 D4: dark ink pill, bottom, 16 above edge.
void showAuthToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message,
            textAlign: TextAlign.center,
            style: AppText.authToast),
        backgroundColor: AppColors.heading.withValues(alpha: 0.92),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: AppSpacing.x4, left: 40, right: 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.tile)),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Signup terms line: muted prefix + two underlined tappable links.
class AuthTermsLine extends StatelessWidget {
  const AuthTermsLine({super.key, required this.onTerms, required this.onPrivacy});
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  static const _style = AppText.authTerms;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: _style,
        children: [
          TextSpan(text: '${AuthStrings.termsPrefix} '),
          WidgetSpan(
            child: GestureDetector(
              onTap: onTerms,
              child: const Text(AuthStrings.termsTerms,
                  style: TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.dash,
                      decorationThickness: 1)),
            ),
          ),
          const TextSpan(text: ' ${AuthStrings.termsAnd} '),
          WidgetSpan(
            child: GestureDetector(
              onTap: onPrivacy,
              child: const Text(AuthStrings.termsPrivacy,
                  style: TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.dash,
                      decorationThickness: 1)),
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
