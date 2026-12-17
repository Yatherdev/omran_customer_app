import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/formatters.dart';

import '../auth_ui.dart';
import '../../../../core/theme/theme.dart';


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
                // حقل مخفي (opacity 0) بيمسك إدخال الأرقام ويربطه بالكيبورد،
                // والأرقام بتتعرض في الخانات اللي فوق. fontSize: context.sizes.f(1) مقصود:
                // مش عايزين أي نص يبان من الحقل نفسه.
                style: TextStyle(fontSize: context.sizes.f(1)),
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
                  style: AppText.of(context).authOtp.copyWith(color: digitColor),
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
                      style: AppText.of(context).authOtp.copyWith(color: digitColor)),
        ),
      ),
    );
  }
}


// ===========================================================================
// v7 widgets (pack sections 4.2-4.5)
// ===========================================================================
