import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../theme/typography.dart';

/// A1 تسجيل الدخول — email only (v7 pack: tabs and the alternate mode and
/// Facebook removed; Google stays behind authFlagsProvider).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _lineError;
  bool _loading = false;
  bool _emailOk = false;
  bool _passwordOk = false;
  String? _socialLoading; // 'google' | 'facebook'

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    var ok = true;
    final email = _email.text.trim();
    if (email.isEmpty) {
      _emailError = AuthStrings.vEmailEmpty;
      ok = false;
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _emailError = AuthStrings.vEmailMalformed;
      ok = false;
    }
    if (_password.text.isEmpty) {
      _passwordError = AuthStrings.vPasswordEmpty;
      ok = false;
    }
    setState(() {});
    return ok;
  }

  Future<void> _login() async {
    if (_loading) return;
    if (!_validate()) return;
    setState(() {
      _loading = true;
      _lineError = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.signInWithEmail(_email.text.trim(), _password.text);
      // success: the router gate replaces the auth stack with the shell
    } on AuthException catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e);
      setState(() {
        _loading = false;
        switch (failure.slot) {
          case AuthErrorSlot.email:
            _emailError = failure.message;
          case AuthErrorSlot.password:
            _passwordError = failure.message;
          case AuthErrorSlot.otp:
          case AuthErrorSlot.newPassword:
          case AuthErrorSlot.none:
            _lineError = failure.message;
        }
      });
      // AUTH-02: resend + route to A4 with the email filled
      if (e.message.toLowerCase().contains('email_not_confirmed')) {
        try {
          await repo.resendSignupOtp(_email.text.trim());
        } catch (_) {}
        if (mounted) {
          context.push('/auth/confirm', extra: {'email': _email.text.trim()});
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _lineError = mapAuthError(e).message;
      });
    }
  }

  Future<void> _social(String provider) async {
    if (_loading || _socialLoading != null) return;
    setState(() => _socialLoading = provider);
    try {
      await ref.read(authRepositoryProvider).signInWithProvider(
            provider == 'google'
                ? OAuthProvider.google
                : OAuthProvider.facebook,
          );
      // returns via deep link -> auth state change -> shell
    } catch (e) {
      if (mounted) {
        setState(() {
          _socialLoading = null;
          _lineError = mapAuthError(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final flags = ref.watch(authFlagsProvider).valueOrNull ?? AuthFlags.fallback;
    return AuthScaffold(
      head: const AuthHeadline(
        firstLine: AuthStrings.loginHeadline1,
        secondLine: AuthStrings.loginHeadline2,
        subtitle: AuthStrings.loginSubtitle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapLogin),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapLogin),
          const AuthTagline(),
          const SizedBox(height: AuthDims.taglineGapLogin),
          AuthEmailField(
            controller: _email,
            error: _emailError,
            enabled: !_loading,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              _emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(v.trim());
              if (_emailError != null) setState(() => _emailError = null);
              setState(() {});
            },
          ),
          const SizedBox(height: AuthDims.fieldGapLogin),
          AuthField(
            label: AuthStrings.passwordLabel,
            controller: _password,
            error: _passwordError,
            obscure: true,
            enabled: !_loading,
            autofillHints: const [AutofillHints.password],
            onChanged: (v) {
              _passwordOk = v.isNotEmpty;
              if (_passwordError != null) setState(() => _passwordError = null);
              setState(() {});
            },
          ),
          const SizedBox(height: AuthDims.forgotGapLogin),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _loading ? null : () => context.push('/auth/forgot'),
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                AuthStrings.forgotPasswordLink,
                style: AppText.authLink,
              ),
            ),
          ),
          const SizedBox(height: AuthDims.buttonGapLogin),
          AuthPrimaryButton(
            label: AuthStrings.loginButton,
            loading: _loading,
            enabled: _emailOk && _passwordOk,
            onPressed: _login,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const SizedBox(height: AuthDims.dividerGapLogin),
          const AuthOrDivider(),
          const SizedBox(height: AuthDims.socialGapLogin),
          if (flags.google)
            AuthSocialButton(
              provider: 'google',
              loading: _socialLoading == 'google',
              onTap: flags.google && !_loading
                  ? () => _social('google')
                  : () {},
            ),
          const SizedBox(height: AuthDims.footerGapLogin),
          AuthFooterLine(
            question: AuthStrings.noAccountLine,
            action: AuthStrings.signupLink,
            onAction: () => context.push('/auth/signup'),
          ),
        ],
      ),
    );
  }
}
