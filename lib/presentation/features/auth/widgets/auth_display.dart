import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';


import '../auth_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/locale_fade.dart';
import '../../../../l10n/app_localizations.dart';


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
    this.width = 280,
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
  static const Color _tileColor = AppColors.brandOrange;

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
            // اللوجو واللمعة زخرفة: قارئ الشاشة مكانش بيلاقي ليبل، فكان
            // بيعلن «صورة» من غير أي معنى. بنستبعدها بدل ما نعلنها.
            ExcludeSemantics(
              child: SvgPicture.asset(
                AuthAssets.lockupLightNor,
                fit: BoxFit.fill,
              ),
            ),
            ExcludeSemantics(
              child: SvgPicture.asset(
                AuthAssets.lockupLightR,
                fit: BoxFit.fill,
                colorFilter: const ColorFilter.mode(
                  AppColors.white,
                  BlendMode.srcIn,
                ),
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
    // العنوان بيفتح مع حركة مفتاح اللغة، مش بيتقفش على أول فريم.
    return LocaleFade(
      child: Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          firstLine,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AuthDims.headlineLineGap),
        Text(
          secondLine,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading).copyWith(color: AppColors.primary),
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
            style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.faint),
          ),
        ],
      ],
    ),
    );
  }
}

/// Two centred tagline lines under the lockup (login + signup + forgot).
class AuthTagline extends StatelessWidget {
  const AuthTagline({
    super.key,
    this.line1,
    this.line2,
  });

  /// فاضيين = النص بلغة العميل من الـARB.
  final String? line1;
  final String? line2;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          line1 ?? AppLocalizations.of(context).authTaglineLine1,
          textAlign: TextAlign.center,
          style: AppText.of(context).cardTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AuthDims.taglineLineGap),
        Text(
          line2 ?? AppLocalizations.of(context).authTaglineLine2,
          textAlign: TextAlign.center,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint),
        ),
      ],
    );
  }
}

/// Glass toast for auth feedback. Slides down from the top with a spring
/// settle, frosted blur behind it, auto-dismisses after ~3 s, tap to close.
/// [isError] picks the accent: red for failures, green for confirmations.
void showAuthToast(
  BuildContext context,
  String message, {
  bool isError = true,
}) {
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _AuthToastOverlay(
      message: message,
      isError: isError,
      onDismissed: entry.remove,
    ),
  );
  overlay.insert(entry);
}

class _AuthToastOverlay extends StatefulWidget {
  const _AuthToastOverlay({
    required this.message,
    required this.isError,
    required this.onDismissed,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismissed;

  @override
  State<_AuthToastOverlay> createState() => _AuthToastOverlayState();
}

class _AuthToastOverlayState extends State<_AuthToastOverlay>
    with SingleTickerProviderStateMixin {
  static const _visibleFor = Duration(milliseconds: 3200);
  static const _dismissFor = Duration(milliseconds: 180);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: _dismissFor,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -0.6),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  ));
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 1, curve: Curves.easeOut),
    reverseCurve: Curves.easeIn,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.92,
    end: 1,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
  ));

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(_visibleFor, _dismiss);
  }

  void _dismiss() {
    _timer?.cancel();
    _controller.reverse().then((_) => widget.onDismissed());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.isError ? AppColors.error : AppColors.success;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AuthDims.edgeInset + 8,
            end: AuthDims.edgeInset + 8,
            top: 8,
          ),
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: _dismiss,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s14, vertical: AppSpace.s12),
                        decoration: BoxDecoration(
                          color: AppColors.authNoticeBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent.withValues(alpha: 0.22),
                              ),
                              child: Icon(
                                widget.isError
                                    ? Icons.error_outline_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 17,
                                color: accent,
                              ),
                            ),
                            const SizedBox(width: AppSpace.s10),
                            Flexible(
                              child: Text(
                                widget.message,
                                style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.white).copyWith(
                                  color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Signup terms line: muted prefix + two underlined tappable links.
class AuthTermsLine extends StatelessWidget {
  const AuthTermsLine({super.key, required this.onTerms, required this.onPrivacy});
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  TextStyle _style(BuildContext context) => AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint);

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: _style(context),
        children: [
          TextSpan(text: '${AppLocalizations.of(context).termsPrefix} '),
          WidgetSpan(
            child: GestureDetector(
              onTap: onTerms,
              child: Text(AppLocalizations.of(context).authTermsTerms,
                  style: _style(context).copyWith(
                      color: AppColors.brandOrange,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.brandOrange,
                      decorationThickness: 1)),
            ),
          ),
          TextSpan(text: ' ${AppLocalizations.of(context).authTermsAnd} '),
          WidgetSpan(
            child: GestureDetector(
              onTap: onPrivacy,
              child: Text(AppLocalizations.of(context).authTermsPrivacy,
                  style: _style(context).copyWith(
                      color: AppColors.brandOrange,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.brandOrange,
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
