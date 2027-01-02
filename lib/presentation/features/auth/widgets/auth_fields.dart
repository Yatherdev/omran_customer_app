import 'package:flutter/material.dart';


import '../auth_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';


/// A labelled auth field with the seven shared states.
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
    this.showLabel = true,
    this.prefixIcon,
    this.onFocusChange,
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
  final bool showLabel;
  final IconData? prefixIcon;
  final ValueChanged<bool>? onFocusChange;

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
    _node = FocusNode()
      ..addListener(() => widget.onFocusChange?.call(_node.hasFocus));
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
        if (widget.showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: AuthDims.gapXs),
            child: Row(
              children: [
                Text(widget.label,
                    style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.fieldLabel)),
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
          padding: EdgeInsetsDirectional.only(
            // لما فيه أيقونة بادئة: بادينج البداية أصغر عشان الأيقونة
            // تبقى أقرب لحرفية الفيلد
            start: widget.prefixIcon != null ? 10 : AppSpace.x5,
            end: AppSpace.x5,
          ),
          child: Row(
            children: [
              if (widget.prefixIcon != null) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpace.s9),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    widget.prefixIcon,
                    size: AppIconSize.xxl,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AuthDims.gapSm),
              ],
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
                  style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.heading),
                  cursorColor: AppColors.heading,
                  textDirection: widget.ltr ? TextDirection.ltr : null,
                  // في العربي زي ما هو بالظبط. في الإنجليزي النص بيبدأ من
                  // الشمال مهما كان نوع الفيلد.
                  textAlign:
                      (widget.ltr ||
                              Directionality.of(context) != TextDirection.rtl)
                          ? TextAlign.start
                          : TextAlign.end,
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
                    hintText: widget.hint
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
                        _obscured ? AppLocalizations.of(context).authActionShow : AppLocalizations.of(context).authActionHide,
                        style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: AppColors.fieldLabel),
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
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.error),
              ),
            ),
          ),
      ],
    );
  }
}

/// The one email field used by login, signup and forgot. LTR text,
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
    this.showLabel = true,
    this.prefixIcon,
    this.height = AuthDims.fieldHeight,
    this.onFocusChange,
  });

  final TextEditingController controller;
  final String? error;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool showLabel;
  final IconData? prefixIcon;
  final double height;
  final ValueChanged<bool>? onFocusChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthField(
      controller: controller,
      label: l10n.email,
      hint: l10n.emailHint,
      error: error,
      enabled: enabled,
      ltr: true,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      autofillHints: const <String>[AutofillHints.email],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      showLabel: showLabel,
      prefixIcon: prefixIcon,
      height: height,
      onFocusChange: onFocusChange,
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
              ? AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint)
              : AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint).copyWith(color: color)),
        ),
      );
}

/// Line-level error shown under a button.
class AuthLineError extends StatelessWidget {
  const AuthLineError(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AuthDims.noteGap),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.error),
        ),
      );
}
