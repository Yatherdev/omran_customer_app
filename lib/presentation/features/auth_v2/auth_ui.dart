import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/auth_strings.dart';

/// Auth-surface tokens (spec 12e-a): an `auth` token set used only by the
/// five auth screens. Values are the approved render's own constants.
abstract final class AuthColors {
  static const ground = Color(0xFFF0EDE9);
  static const field = Color(0xFFFFFFFF);
  static const fieldDisabled = Color(0xFFF7F4F0);
  static const fieldBorderReal = Color(0xFFDDD5CA);
  static const fieldBorderDisabled = Color(0xFFE0D8CF);
  static const ink = Color(0xFF2A1D14);
  static const label = Color(0xFF7A6B5E);
  static const muted = Color(0xFF8A7C6F);
  static const accent = Color(0xFF4E3423);
  static const onAccent = Color(0xFFF6EEE0);
  static const accentPressed = Color(0xFF3E2917);
  static const error = Color(0xFF8C3A2B);
  static const dash = Color(0xFFCFC2B2);
  static const dashDisabled = Color(0xFFD8CFC3);
  static const tickBg = Color(0xFFF2F7F3);
  static const tick = Color(0xFF3F6B4E);
  static const pillBg = Color(0xFFF7F4F0);
  static const facebook = Color(0xFF1877F2);
  static const closeIcon = Color(0xFF5A524B);
  static const backIcon = Color(0xFF3B302A);
  static const googleBlue = Color(0xFF4285F4);
}

// IBM Plex Sans Arabic ships Regular + Bold only; spec weight 600 maps to the
// nearest bundled weight (Bold) per section 3b "use the nearest bundled one".
const String _plex = 'IBMPlexSansArabic';

TextStyle _t(double size, FontWeight w, Color c,
        {double? height, double? spacing}) =>
    TextStyle(
      fontFamily: _plex,
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: spacing,
      color: c,
    );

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
    final ink = AuthColors.ink;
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
    this.onBack,
    this.onClose,
    this.bottom,
  });

  final Widget child;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.ground,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Stack(
                children: [
                  if (onBack != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 18),
                        child: _GlyphButton(
                          icon: Icons.chevron_right,
                          size: 16,
                          color: AuthColors.backIcon,
                          onTap: onBack!,
                        ),
                      ),
                    ),
                  if (onClose != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 18),
                        child: _GlyphButton(
                          icon: Icons.close,
                          size: 14,
                          color: AuthColors.closeIcon,
                          onTap: onClose!,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, cons) => SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.only(
                      start: 24, end: 24, bottom: 18),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        minHeight: math.max(0.0, cons.maxHeight - 18)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [child],
                    ),
                  ),
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: 24, end: 24, bottom: 18),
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
      this.size = 16,
      this.color = AuthColors.ink});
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
        width: 36,
        height: 36,
        child: Icon(icon, size: size, color: color),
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
    this.height = 66,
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
  bool _focused = false;
  bool _obscured = true;
  late final FocusNode _node;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscure;
    _node = FocusNode()
      ..addListener(() => setState(() => _focused = _node.hasFocus));
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    final borderColor = hasError
        ? AuthColors.error
        : !widget.enabled
            ? AuthColors.fieldBorderDisabled
            : _focused
                ? AuthColors.ink
                : AuthColors.fieldBorderReal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              Text(widget.label,
                  style: _t(13.5, FontWeight.w600, AuthColors.label)),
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
                ? AuthColors.fieldDisabled
                : AuthColors.field,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  style: _t(16.5, FontWeight.w400, AuthColors.ink),
                  cursorColor: AuthColors.ink,
                  textDirection: widget.ltr ? TextDirection.ltr : null,
                  textAlign: widget.ltr ? TextAlign.left : TextAlign.right,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    counterText: '',
                    hintText: widget.hint,
                    hintStyle:
                        _t(16.5, FontWeight.w400, AuthColors.muted),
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
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Text(
                        _obscured ? AuthStrings.actionShow : AuthStrings.actionHide,
                        style: _t(13, FontWeight.w600, AuthColors.label),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                widget.error!,
                style: _t(12.5, FontWeight.w400, AuthColors.error,
                    height: 1.65),
              ),
            ),
          ),
      ],
    );
  }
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
    this.height = 66,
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
    final bg = disabled
        ? AuthColors.fieldDisabled
        : _pressed
            ? AuthColors.accentPressed
            : AuthColors.accent;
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
          borderRadius: BorderRadius.circular(18),
          boxShadow: disabled || widget.loading
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF4E3423).withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: widget.loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AuthColors.onAccent,
                  ),
                )
              : Text(
                  widget.label,
                  style: _t(19, FontWeight.w700, disabled ? AuthColors.muted : AuthColors.onAccent,
                      spacing: -0.2),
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
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(AuthStrings.dividerOr,
              style: _t(13, FontWeight.w400, AuthColors.muted)),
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
      Container(height: 1, color: AuthColors.fieldBorderReal);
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
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AuthColors.field,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AuthColors.fieldBorderReal, width: 1.5),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AuthColors.label,
                  ),
                )
              : provider == 'google'
                  ? const _GoogleGlyph()
                  : const _FacebookGlyph(),
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 24,
        height: 24,
        child: CustomPaint(painter: _GooglePainter()),
      );
}

class _GooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      const Color(0xFF4285F4),
      const Color(0xFF34A853),
      const Color(0xFFFBBC05),
      const Color(0xFFEA4335),
    ];
    // simplified four-colour G built from arcs
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (var i = 0; i < 4; i++) {
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.32
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.72),
        i * math.pi / 2 - 0.5,
        math.pi / 2 + 0.4,
        false,
        paint,
      );
    }
    final bar = Paint()
      ..color = colors[2]
      ..strokeWidth = r * 0.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(c.dx, c.dy - r * 0.05), Offset(c.dx + r * 0.55, c.dy - r * 0.05), bar);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FacebookGlyph extends StatelessWidget {
  const _FacebookGlyph();
  @override
  Widget build(BuildContext context) => const Text(
        'f',
        style: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: AuthColors.facebook,
          height: 1,
        ),
      );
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: '$question ',
                  style: _t(14, FontWeight.w400, AuthColors.label)),
              TextSpan(
                  text: action,
                  style: _t(14, FontWeight.w700, AuthColors.ink)),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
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
        padding: const EdgeInsets.only(top: 14),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _t(12.5, FontWeight.w400, color ?? AuthColors.muted,
              height: 1.65),
        ),
      );
}

/// Line-level error shown under a button (spec 6a1 step 5).
class AuthLineError extends StatelessWidget {
  const AuthLineError(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _t(12.5, FontWeight.w400, AuthColors.error, height: 1.65),
        ),
      );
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
        ? AuthColors.error
        : !widget.enabled
            ? AuthColors.fieldBorderDisabled
            : AuthColors.fieldBorderReal;
    return SizedBox(
      height: 66,
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _cell(i, text, border)),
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
        ? AuthColors.ink
        : !widget.enabled
            ? AuthColors.dashDisabled
            : AuthColors.dash;
    return GestureDetector(
      onTap: widget.enabled ? () => _focus.requestFocus() : null,
      child: Container(
        height: 66,
        decoration: BoxDecoration(
          color: !widget.enabled ? AuthColors.fieldDisabled : AuthColors.field,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: filled ? AuthColors.ink : border, width: 1.5),
        ),
        child: Center(
          child: filled
              ? Text(
                  text[i],
                  style: _t(26, FontWeight.w700, digitColor),
                )
              : isCurrent
                  ? FadeTransition(
                      opacity: _caret,
                      child: Container(
                        width: 2,
                        height: 24,
                        color: AuthColors.ink,
                      ),
                    )
                  : Text('—',
                      style: _t(26, FontWeight.w700, digitColor)),
        ),
      ),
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
            style: _t(12.5, FontWeight.w400, Colors.white)),
        backgroundColor: AuthColors.ink.withValues(alpha: 0.92),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 16, left: 40, right: 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
}
