import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/auth_strings.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';

import '../auth_ui.dart';


/// The approved lockup: 118 tall, width follows the 986:426 artwork ratio,
/// with the brand clear space (4.69%) baked into the widget box.
class AuthLockup extends StatelessWidget {
  const AuthLockup({super.key, this.height = AuthDims.lockupHeight});

  final double height;

  @override
  Widget build(BuildContext context) {
    final double clear = height * AuthDims.lockupClear;
    return Padding(
      padding: EdgeInsets.all(clear),
      child: Center(
        child: SizedBox(
          height: height,
          width: height * AuthDims.lockupAspect,
          child: SvgPicture.asset(
            AuthAssets.lockupLight,
            height: height,
            width: height * AuthDims.lockupAspect,
            fit: BoxFit.contain,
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
