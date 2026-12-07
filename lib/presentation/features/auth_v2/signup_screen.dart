import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';

/// A2 إنشاء حساب (spec 6a3, PDF C2). Mandatory: no customer reaches the app
/// without an account. Three fields, one walnut button, social row, terms.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, this.initialEmail, this.initialName});

  /// Pre-populated when returning from A4 «غيّر الإيميل» (name+email kept,
  /// password always empty per spec).
  final String? initialEmail;
  final String? initialName;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _password;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _lineError;
  bool _loading = false;
  String? _socialLoading;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    _email = TextEditingController(text: widget.initialEmail ?? '');
    _password = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool _validate() {
    var ok = true;
    final name = _name.text.trim();
    if (name.isEmpty) {
      _nameError = AuthStrings.vNameEmpty;
      ok = false;
    } else if (name.length < 2) {
      _nameError = AuthStrings.vNameShort;
      ok = false;
    }
    final email = _email.text.trim();
    if (email.isEmpty) {
      _emailError = AuthStrings.vEmailEmpty;
      ok = false;
    } else if (!_emailRe.hasMatch(email)) {
      _emailError = AuthStrings.vEmailMalformed;
      ok = false;
    }
    if (_password.text.isEmpty) {
      _passwordError = AuthStrings.vPasswordChoose;
      ok = false;
    } else if (_password.text.length < 8) {
      _passwordError = AuthStrings.vPasswordShort;
      ok = false;
    }
    setState(() {});
    return ok;
  }

  Future<void> _signup() async {
    if (_loading) return;
    if (!_validate()) return;
    setState(() {
      _loading = true;
      _lineError = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      final res = await repo.signUpWithEmail(
        _email.text.trim(),
        _password.text,
        fullName: _name.text.trim(),
      );
      if (!mounted) return;
      // Branch on the response, not a flag (spec 6a3 step 4):
      // confirmation ON -> user with no session -> A4; OFF -> session -> shell.
      if (res.session == null) {
        context.pushReplacement('/auth/confirm',
            extra: {
              'email': _email.text.trim(),
              'name': _name.text.trim(),
            });
      }
      // session != null: the router gate swaps to the shell by itself.
    } on AuthException catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e);
      setState(() {
        _loading = false;
        switch (failure.slot) {
          case AuthErrorSlot.email:
            _emailError = failure.message;
          case AuthErrorSlot.password:
          case AuthErrorSlot.newPassword:
            _passwordError = failure.message;
          case AuthErrorSlot.otp:
          case AuthErrorSlot.none:
            _lineError = failure.message;
        }
      });
      // user_already_exists after a successful signup means the account
      // exists and the person is mid-confirmation -> A4, not an error.
      if (e.message.toLowerCase().contains('already')) {
        context.push('/auth/confirm',
            extra: {
              'email': _email.text.trim(),
              'name': _name.text.trim(),
            });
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
    void clear(String? which) => setState(() {
          if (which == 'name') _nameError = null;
          if (which == 'email') _emailError = null;
          if (which == 'password') _passwordError = null;
        });

    return AuthScaffold(
      onBack: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OmranMark(size: 76),
          const SizedBox(height: 18),
          Text(
            AuthStrings.signupTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.14,
              letterSpacing: -1.1,
              color: AuthColors.ink,
            ),
          ),
          const SizedBox(height: 24),
          AuthField(
            label: AuthStrings.fieldName,
            hint: AuthStrings.fieldNameHint,
            controller: _name,
            error: _nameError,
            enabled: !_loading,
            height: 62,
            textInputAction: TextInputAction.next,
            onChanged: (_) => clear('name'),
          ),
          const SizedBox(height: 14),
          AuthField(
            label: AuthStrings.fieldEmail,
            hint: AuthStrings.fieldEmailHint,
            controller: _email,
            error: _emailError,
            enabled: !_loading,
            ltr: true,
            keyboardType: TextInputType.emailAddress,
            height: 62,
            textInputAction: TextInputAction.next,
            onChanged: (_) => clear('email'),
          ),
          const SizedBox(height: 14),
          AuthField(
            label: AuthStrings.fieldPassword,
            hint: AuthStrings.fieldPasswordHintSignup,
            controller: _password,
            error: _passwordError,
            obscure: true,
            enabled: !_loading,
            height: 62,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _signup(),
            trailing: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                AuthStrings.rulePassword,
                style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.muted,
                ),
              ),
            ),
            onChanged: (_) => clear('password'),
          ),
          const SizedBox(height: 28),
          AuthPrimaryButton(
            label: AuthStrings.ctaSignup,
            height: 62,
            loading: _loading,
            onPressed: _signup,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const SizedBox(height: 20),
          const AuthOrDivider(),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AuthSocialButton(
                provider: 'facebook',
                loading: _socialLoading == 'facebook',
                onTap: flags.facebook && !_loading
                    ? () => _social('facebook')
                    : () {},
              ),
              const SizedBox(width: 12),
              AuthSocialButton(
                provider: 'google',
                loading: _socialLoading == 'google',
                onTap: flags.google && !_loading
                    ? () => _social('google')
                    : () {},
              ),
            ],
          ),
          const SizedBox(height: 18),
          AuthFooterLine(
            question: AuthStrings.footerHaveAccount,
            action: AuthStrings.footerLogin,
            onAction: () => context.pop(),
          ),
          _TermsLine(
            onTerms: () => context.push('/account/legal/terms'),
            onPrivacy: () => context.push('/account/legal/privacy'),
          ),
        ],
      ),
    );
  }
}

class _TermsLine extends StatelessWidget {
  const _TermsLine({required this.onTerms, required this.onPrivacy});
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  static const _style = TextStyle(
    fontFamily: 'IBMPlexSansArabic',
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 1.65,
    color: AuthColors.muted,
  );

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
                      decorationColor: AuthColors.dash,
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
                      decorationColor: AuthColors.dash,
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
