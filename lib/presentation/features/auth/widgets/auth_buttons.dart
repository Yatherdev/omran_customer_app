import 'package:flutter/material.dart';


import '../auth_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';


/// The one walnut button. Never disabled-by-validation: screens validate on
/// tap. [loading] keeps the walnut fill with a light spinner.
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
    // الزرار المقفول لازم يبان مقفول: خلفية باهتة ونص رمادي.
    final bg = disabled
        ? AppColors.primary.withValues(alpha: 0.32)
        : _pressed
            ? AppColors.accentPressed
            : AppColors.primary;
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
                  style: AppText.of(context).button.copyWith(
                        color: disabled
                            ? AppColors.onAccent.withValues(alpha: 0.75)
                            : AppColors.onAccent,
                      ),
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
          child: Text(AppLocalizations.of(context).authDividerOr,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint)),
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
    // Center keeps the 56px box centred inside stretch columns.
    return Center(
      child: GestureDetector(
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
                  ? Image.asset('assets/brand/google-g.png',
                      width: AppSpace.x6, height: AppSpace.x6)
                  : const Icon(Icons.facebook,
                      size: AuthDims.iconXl, color: AppColors.socialFacebook),
        ),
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
        padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                  text: '$question ',
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.fieldLabel)),
              TextSpan(
                  text: action,
                  style: AppText.of(context).button.copyWith(color: AppColors.heading)),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
