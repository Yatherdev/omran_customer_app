import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/theme/theme.dart';

/// A3 نسيت الباسورد (spec 6a4). No separate "check your email" screen
/// (DECISION D7): on success the button locks for 60 s as «اتبعت» and the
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


  String? _emailErrorFor(String v) {
    final e = v.trim();
    return e.isEmpty ? AuthStrings.vEmailEmpty : null;
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading) return;
    _emailTouched = true;
    _emailError = _emailErrorFor(_email.text);
    setState(() {});
    if (_emailError != null) return;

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
      final failure = mapAuthError(e);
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
      head: const AuthHeadline(
        firstLine: AuthStrings.forgotHeadline1,
        secondLine: AuthStrings.forgotHeadline2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapForgot),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapForgot),
          const AuthTagline(
            line1: AuthStrings.forgotTagline1,
            line2: AuthStrings.forgotTagline2,
          ),
          const SizedBox(height: AuthDims.taglineGapForgot),
          AuthEmailField(
            controller: _email,
            error: _emailError,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.mail_outline_rounded,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_emailTouched) {
                _emailError = _emailErrorFor(_email.text);
              }
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _emailTouched = true;
                _emailError = _emailErrorFor(_email.text);
              });
            },
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: AppSpace.x4),
          AuthPrimaryButton(
            label: AuthStrings.sendCodeButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _send,
          ),
          const SizedBox(height: AppSpace.x5),
          AuthFooterLine(
            question: AuthStrings.rememberedItLine,
            action: AuthStrings.loginLink,
            onAction: () => context.push('/auth/login'),
          ),
        ],
      ),
    );
  }
}
