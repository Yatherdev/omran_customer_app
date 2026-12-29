import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';

/// نسيت الباسورد. No separate "check your email" screen:
/// on success the button locks for 60 s as «اتبعت» and the
/// note names the address, in place.
class ForgotScreen extends ConsumerStatefulWidget {
  const ForgotScreen({super.key});

  @override
  ConsumerState<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends ConsumerState<ForgotScreen> {
  final _email = TextEditingController();
  String? _emailError;
  bool _loading = false;
  bool _emailTouched = false;



  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading) return;
    _emailTouched = true;
    _emailError = emailFieldError(_email.text, l10n: AppLocalizations.of(context));
    setState(() {});
    if (_emailError != null) {
      showAuthToast(context, _emailError!);
      return;
    }

    setState(() {
      _loading = true;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordReset(_email.text.trim());
      if (!mounted) return;
      // Supabase returns success even for unregistered addresses by design;
      // never reveal which — confirm with the snackbar, keep the screen.
      setState(() => _loading = false);
      showAuthToast(
        context,
        '${AuthStrings.eForgotSentOn} ${_email.text.trim()}',
        isError: false,
      );
    } catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e, l10n: AppLocalizations.of(context));
      if (failure.slot == AuthErrorSlot.email) {
        setState(() {
          _loading = false;
          _emailError = failure.message;
        });
      } else {
        setState(() => _loading = false);
        showAuthToast(context, failure.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      onBack: () => context.pop(),
      head: AuthHeadline(
        firstLine: AppLocalizations.of(context).authForgotHeadline1,
        secondLine: AppLocalizations.of(context).authForgotHeadline2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapForgot),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapForgot),
          AuthTagline(
            line1: AppLocalizations.of(context).authForgotTagline1,
            line2: AppLocalizations.of(context).authForgotTagline2,
          ),
          const SizedBox(height: AuthDims.taglineGapForgot),
          AuthEmailField(
            controller: _email,
            error: null,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.mail_outline_rounded,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_emailTouched) {
                _emailError = emailFieldError(_email.text, l10n: AppLocalizations.of(context));
              }
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _emailTouched = true;
                _emailError = emailFieldError(_email.text, l10n: AppLocalizations.of(context));
              });
            },
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: AppSpace.x4),
          AuthPrimaryButton(
            label: AppLocalizations.of(context).authSendCodeButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _send,
          ),
          const SizedBox(height: AppSpace.x5),
          AuthFooterLine(
            question: AppLocalizations.of(context).authRememberedItLine,
            action: AppLocalizations.of(context).authLoginLink,
            onAction: () => context.push('/auth/login'),
          ),
        ],
      ),
    );
  }
}
