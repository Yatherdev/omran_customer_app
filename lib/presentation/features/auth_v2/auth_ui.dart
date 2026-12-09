import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/formatters.dart';
import '../../../core/auth_strings.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// v7 geometry tokens (pack section 2). Every measured value on the six
/// approved auth screens lives here.
abstract final class AuthDims {
  const AuthDims._();

  // the card
  static const double cardInset = 22;
  static const double cardRadius = 28;
  static const double cardPaddingH = AppSpacing.x6;
  static const double cardPaddingTop = 24;
  static const double cardPaddingBottom = 22;

  // the lockup, sized by height only
  static const double lockupHeight = 88;
  static const double lockupAspect = 986 / 426;
  static const double lockupClear = 0.0469;
  static const double lockupWidgetHeight = lockupHeight * (1 + 2 * lockupClear);

  // the two gaps around the lockup, per screen
  static const double markGapLogin = 42;
  static const double formGapLogin = 36;
  static const double taglineGapLogin = 42;

  // login-only gaps (approved spec)
  static const double fieldGapLogin = 25;
  static const double forgotGapLogin = 17;
  static const double buttonGapLogin = 28;
  static const double dividerGapLogin = 25;
  static const double socialGapLogin = 25;
  static const double footerGapLogin = 34;
  static const double markGapSignup = 8;
  static const double formGapSignup = 10;
  static const double taglineGapSignup = 10;
  static const double markGapForgot = 8;
  static const double formGapForgot = 10;
  static const double markGapConfirm = 8;
  static const double formGapConfirm = 10;
  static const double markGapReset = 4;
  static const double formGapReset = 4;
  static const double topGapSuccess = 24;
  static const double markGapSuccess = 18;

  // the headline block
  static const double headlineLineGap = 11;
  static const double titleBarWidth = 40;
  static const double titleBarHeight = 4;
  static const double titleBarRadius = 2;
  static const double gapAfterHeadline = 22;
  static const double gapAfterBar = 28;

  // the tagline
  static const double taglineLineGap = 8;

  // fields and buttons
  static const double fieldHeight = 50;
  static const double fieldRadius = AppRadius.chip;
  static const double fieldGap = 10;
  static const double buttonHeight = 44;
  static const double buttonRadius = AppRadius.chip;

  // the OTP row
  static const double otpBoxWidth = 41.5;
  static const double otpBoxHeight = 58;
  static const double otpBoxRadius = AppRadius.button;
  static const double otpBoxGap = 9.5;

  // success
  static const double successCircle = 78;
  static const double successCheckIcon = 36;

  // the back control
  static const double backCircle = 40;
  static const double headerGap = 11;

  // chrome and widget metrics
  static const double actionBarHeight = 44;
  static const double edgeInset = 18;
  static const double glyphButton = 36;
  static const double touchTarget = 48;
  static const double socialButton = 56;
  static const double toastInset = 40;
  static const double caretWidth = 2;
  static const double caretHeight = 22;
  static const double gapXs = 9;
  static const double gapSm = 10;
  static const double cardPad = 14;
  static const double noteGap = 14;
  static const double orPad = 14;
  static const double successCheckGap = 21;
  static const double successSectionGap = 22;

  // icon sizes
  static const double iconXs = 14;
  static const double iconSm = 16;
  static const double iconMd = 18;
  static const double iconLg = 20;
  static const double iconXl = 26;
}

/// Asset paths for the v7 auth kit.
abstract final class AuthAssets {
  static const String lockupLight = 'assets/brand/omran-lockup-light.svg';
  static const String lockupLightNor =
      'assets/brand/omran-lockup-light-nor.svg';
  static const String lockupLightR = 'assets/brand/omran-lockup-light-r.svg';
}

/// cubic-bezier solver for the three approved easings (spec 5b).
double _cubicBezier(double x1, double y1, double x2, double y2, double x) {
  double cx(double t) =>
      3 * x1 * t * (1 - t) * (1 - t) + 3 * x2 * t * t * (1 - t) + t * t * t;
  double cy(double t) =>
      3 * y1 * t * (1 - t) * (1 - t) + 3 * y2 * t * t * (1 - t) + t * t * t;
  var t = x;
  for (var i = 0; i < 8; i++) {
    final d = cx(t) - x;
    if (d.abs() < 1e-5) break;
    final dt = cx(t + 0.001) - cx(t - 0.001);
    if (dt.abs() < 1e-6) break;
    t = (t - d / dt).clamp(0.0, 1.0);
  }
  return cy(t);
}

double _easeDraw(double t) => _cubicBezier(0.16, 1, 0.3, 1, t);
double _easeSettle(double t) => _cubicBezier(0.22, 1, 0.36, 1, t);
double _easeDot(double t) => _cubicBezier(0.34, 1.56, 0.64, 1, t);

/// The Omran mark: three concentric rings + centre dot, drawn as geometry
/// from the approved numbers (spec 4a). [progress] 0..1 drives the once-only
/// intro; 1 is the settled frame, identical to the static mark.
class OmranMark extends StatelessWidget {
  const OmranMark({super.key, this.size = 96, this.progress});

  final double size;

  /// null = settled frame. 0..1 = intro timeline (spec 5b, 90f @60fps).
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(progress: progress),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({this.progress});
  final double? progress;

  // timeline in ms of 1500
  static const _outer = (0.0, 420.0);
  static const _middle = (260.0, 640.0);
  static const _inner = (520.0, 820.0);
  static const _dot = (760.0, 980.0);
  static const _settle = (900.0, 1200.0);

  double _seg(double t, (double, double) range, double Function(double) ease) {
    final p = ((t - range.$1) / (range.$2 - range.$1)).clamp(0.0, 1.0);
    return p <= 0 ? 0 : ease(p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ink = AppColors.heading;
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 / 48 * size.width
      ..strokeCap = StrokeCap.butt;
    final fill = Paint()..color = ink;

    final t = progress == null ? 1500.0 : progress! * 1500.0;
    final u = size.width / 48; // 48-unit box -> pixels
    final c = Offset(size.width / 2, size.height / 2);

    // settle: whole mark 1.04 -> 1.00 between 900 and 1200 ms
    final settleP = _seg(t, _settle, _easeSettle);
    final scale = 1.04 - 0.04 * settleP;

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    canvas.translate(-c.dx, -c.dy);

    void ring(double radius, double sweepDeg, {double startDeg = 325.2}) {
      if (sweepDeg <= 0) return;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * u),
        startDeg * math.pi / 180,
        sweepDeg * math.pi / 180,
        false,
        stroke,
      );
    }

    // outer ring draws its 339.6 deg arc (seam at 315 deg) f0-f25
    final outerP = _seg(t, _outer, _easeDraw);
    ring(21.6, 339.6 * outerP);

    // middle + inner are closed rings drawing 360 deg, f16-f38 / f31-f49
    final midP = _seg(t, _middle, _easeDraw);
    ring(14.4, 360 * midP, startDeg: -90);
    final innerP = _seg(t, _inner, _easeDraw);
    ring(7.2, 360 * innerP, startDeg: -90);

    // centre dot scales 0->1 with overshoot f46-f59
    final dotP = _seg(t, _dot, _easeDot);
    if (dotP > 0) {
      canvas.drawCircle(c, 2.4 * u * dotP, fill);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.progress != progress;
}

/// Auth screen scaffold: #F0EDE9 ground, 44 action bar, body vertically
/// centred between bar and bottom with 18 bottom padding (spec 3d).
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.head,
    this.onBack,
    this.onClose,
    this.bottom,
  });

  final Widget child;

  /// Rendered above the child, under the back row (v7 headline slot).
  final Widget? head;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: (onBack != null || onClose != null)
                  ? AuthDims.actionBarHeight
                  : 0,
              child: Stack(
                children: [
                  if (onBack != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: AuthDims.edgeInset),
                        child: _BackCircle(onTap: onBack!),
                      ),
                    ),
                  if (onClose != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: AuthDims.edgeInset),
                        child: _GlyphButton(
                          icon: Icons.close,
                          size: AuthDims.iconXs,
                          color: AppColors.muted,
                          onTap: onClose!,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AuthDims.cardInset),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius:
                        BorderRadius.circular(AuthDims.cardRadius),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AuthDims.cardRadius),
                    child: SingleChildScrollView(
                      padding: const EdgeInsetsDirectional.only(
                          start: AuthDims.cardPaddingH,
                          end: AuthDims.cardPaddingH,
                          top: AuthDims.cardPaddingTop,
                          bottom: AuthDims.cardPaddingBottom),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (head != null) head!,
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.x6, end: AppSpacing.x6, bottom: AuthDims.edgeInset),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}

class _GlyphButton extends StatelessWidget {
  const _GlyphButton(
      {required this.icon,
      required this.onTap,
      this.size = AuthDims.iconSm,
      this.color = AppColors.heading});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: AuthDims.glyphButton,
        height: AuthDims.glyphButton,
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

/// v7 back control: 40 circle, chip fill, chevron (pack 4.9c).
class _BackCircle extends StatelessWidget {
  const _BackCircle({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: AuthDims.backCircle,
        height: AuthDims.backCircle,
        decoration: const BoxDecoration(
          color: AppColors.cardTop,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.chevron_right,
            size: 20, color: AppColors.heading),
      ),
    );
  }
}

/// A labelled auth field with the seven shared states (spec 3f).
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.obscure = false,
    this.enabled = true,
    this.ltr = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.maxLength,
    this.trailing,
    this.autofocus = false,
    this.height = AuthDims.fieldHeight,
    this.showPasswordToggle = true,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final bool obscure;
  final bool enabled;
  final bool ltr;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final Widget? trailing;
  final bool autofocus;
  final double height;
  final bool showPasswordToggle;
  final Iterable<String>? autofillHints;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _obscured = true;
  late final FocusNode _node;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscure;
    _node = FocusNode();
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    final borderColor = hasError ? AppColors.error : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AuthDims.gapXs),
          child: Row(
            children: [
              Text(widget.label,
                  style: AppText.authLabel),
              if (widget.trailing != null) ...[
                const Spacer(),
                widget.trailing!,
              ],
            ],
          ),
        ),
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: !widget.enabled
                ? AppColors.cardTop
                : AppColors.white,
            borderRadius: BorderRadius.circular(AuthDims.fieldRadius),
            border: borderColor == null
                ? null
                : Border.all(color: borderColor, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x5),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _node,
                  enabled: widget.enabled,
                  obscureText: _obscured,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  maxLength: widget.maxLength,
                  autofocus: widget.autofocus,
                  autofillHints: widget.autofillHints,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: AppText.authField,
                  cursorColor: AppColors.heading,
                  textDirection: widget.ltr ? TextDirection.ltr : null,
                  textAlign: widget.ltr ? TextAlign.left : TextAlign.right,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    fillColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    counterText: '',
                    hintText: widget.hint,
                    hintStyle:
                        AppText.authField.copyWith(color: AppColors.faint),
                  ),
                ),
              ),
              if (widget.obscure && widget.showPasswordToggle)
                GestureDetector(
                  onTap: widget.enabled
                      ? () => setState(() => _obscured = !_obscured)
                      : null,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: AuthDims.touchTarget,
                    height: AuthDims.touchTarget,
                    child: Center(
                      child: Text(
                        _obscured ? AuthStrings.actionShow : AuthStrings.actionHide,
                        style: AppText.authLabel,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: AuthDims.gapXs),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                widget.error!,
                style: AppText.authError,
              ),
            ),
          ),
      ],
    );
  }
}

/// The one email field used by login, signup and forgot (v7 4.4). LTR text,
/// same pill as every other field.
class AuthEmailField extends StatelessWidget {
  const AuthEmailField({
    super.key,
    required this.controller,
    this.error,
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? error;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return AuthField(
      controller: controller,
      label: AuthStrings.emailLabel,
      hint: 'name@example.com',
      error: error,
      enabled: enabled,
      ltr: true,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      autofillHints: const <String>[AutofillHints.email],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}

/// Small muted note, centred, wraps to two lines (3f).
class AuthNote extends StatelessWidget {
  const AuthNote(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AuthDims.noteGap),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: (color == null
              ? AppText.authNote
              : AppText.authNote.copyWith(color: color)),
        ),
      );
}

/// Line-level error shown under a button (spec 6a1 step 5).
class AuthLineError extends StatelessWidget {
  const AuthLineError(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AuthDims.noteGap),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.authError,
        ),
      );
}

/// The one walnut button. Never disabled-by-validation: screens validate on
/// tap (DECISION D2). [loading] keeps the walnut fill with a light spinner.
class AuthPrimaryButton extends StatefulWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.enabled = true,
    this.height = AuthDims.buttonHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool enabled;
  final double height;

  @override
  State<AuthPrimaryButton> createState() => _AuthPrimaryButtonState();
}

class _AuthPrimaryButtonState extends State<AuthPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled;
    final bg = _pressed ? AppColors.accentPressed : AppColors.primary;
    return GestureDetector(
      onTapDown: disabled || widget.loading
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: disabled || widget.loading
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AuthDims.buttonRadius),
          boxShadow: null,
        ),
        child: Center(
          child: widget.loading
              ? const SizedBox(
                  width: AuthDims.iconLg,
                  height: AuthDims.iconLg,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onAccent,
                  ),
                )
              : Text(
                  widget.label,
                  style: AppText.authButton,
                ),
        ),
      ),
    );
  }
}

/// «أو» divider: 13 muted word between two hairlines.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _Hairline()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AuthDims.orPad),
          child: Text(AuthStrings.dividerOr,
              style: AppText.authCaption),
        ),
        const Expanded(child: _Hairline()),
      ],
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: AppColors.inputBorder);
}

/// One social button: 56x56 white, hairline, brand glyph only (3f).
class AuthSocialButton extends StatelessWidget {
  const AuthSocialButton({
    super.key,
    required this.provider,
    required this.onTap,
    this.loading = false,
  });

  /// 'google' or 'facebook'
  final String provider;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: AuthDims.socialButton,
        height: AuthDims.socialButton,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: AuthDims.iconMd,
                  height: AuthDims.iconMd,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.fieldLabel,
                  ),
                )
              : provider == 'google'
                  ? Image.asset('assets/brand/google-g@2x.png',
                      width: AppSpacing.x6, height: AppSpacing.x6)
                  : const Icon(Icons.facebook,
                      size: AuthDims.iconXl, color: AppColors.socialFacebook),
        ),
      ),
    );
  }
}




/// Footer line: muted question + bold ink action (3f).
class AuthFooterLine extends StatelessWidget {
  const AuthFooterLine({
    super.key,
    required this.question,
    required this.action,
    required this.onAction,
  });

  final String question;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onAction,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x3),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: '$question ',
                  style: AppText.authMeta),
              TextSpan(
                  text: action,
                  style: AppText.authAction),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// The six-cell OTP row with a blinking caret on the current cell (3f).
/// One hidden text field drives input; paste and backspace work natively.
class AuthOtpRow extends StatefulWidget {
  const AuthOtpRow({
    super.key,
    required this.controller,
    this.error = false,
    this.enabled = true,
    this.autofocus = false,
    this.onCompleted,
    this.onChanged,
    this.focusNode,
  });

  final TextEditingController controller;
  final bool error;
  final bool enabled;
  final bool autofocus;
  final VoidCallback? onCompleted;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  @override
  State<AuthOtpRow> createState() => _AuthOtpRowState();
}

class _AuthOtpRowState extends State<AuthOtpRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _caret;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _caret = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 530))
      ..repeat(reverse: true);
    _focus = widget.focusNode ?? FocusNode();
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _caret.dispose();
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _onText() {
    widget.onChanged?.call(widget.controller.text);
    if (widget.controller.text.length == 6) widget.onCompleted?.call();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final border = widget.error
        ? AppColors.error
        : !widget.enabled
            ? AppColors.hairline
            : AppColors.inputBorder;
    return SizedBox(
      height: AuthDims.otpBoxHeight,
      child: Stack(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: AuthDims.otpBoxGap),
                _cell(i, text, border),
              ],
            ],
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                showCursor: false,
                enableInteractiveSelection: true,
                style: const TextStyle(fontSize: 1),
                cursorColor: Colors.transparent,
                decoration: const InputDecoration(
                    border: InputBorder.none, isCollapsed: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(int i, String text, Color border) {
    final filled = i < text.length;
    final isCurrent = i == text.length && widget.enabled;
    final digitColor = filled
        ? AppColors.heading
        : !widget.enabled
            ? AppColors.hairline
            : AppColors.dash;
    return GestureDetector(
      onTap: widget.enabled ? () => _focus.requestFocus() : null,
      child: Container(
        width: AuthDims.otpBoxWidth,
        height: AuthDims.otpBoxHeight,
        decoration: BoxDecoration(
          color: !widget.enabled ? AppColors.cardTop : AppColors.white,
          borderRadius: BorderRadius.circular(AuthDims.otpBoxRadius),
          border: Border.all(
              color: filled ? AppColors.heading : border, width: 1.5),
        ),
        child: Center(
          child: filled
              ? Text(
                  toArabicDigits(text[i]),
                  style: AppText.authOtp.copyWith(color: digitColor),
                )
              : isCurrent
                  ? FadeTransition(
                      opacity: _caret,
                      child: Container(
                        width: AuthDims.caretWidth,
                        height: AuthDims.caretHeight,
                        color: AppColors.heading,
                      ),
                    )
                  : Text('—',
                      style: AppText.authOtp.copyWith(color: digitColor)),
        ),
      ),
    );
  }
}


// ===========================================================================
// v7 widgets (pack sections 4.2-4.5)
// ===========================================================================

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
    this.width = 273.1,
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

  // The #C8742C rect inside omran-lockup-light.svg (x 536.84, y 258,
  // 145x171) expressed as fractions of the viewBox '107 130 986 426'.
  static const double _tileLeft = (536.84 - 107) / 986;
  static const double _tileTop = (258 - 130) / 426;
  static const double _tileWidth = 145 / 986;
  static const double _tileHeight = 171 / 426;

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
    return SizedBox(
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
