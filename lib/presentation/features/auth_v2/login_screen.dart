import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';

/// A1 تسجيل الدخول — email state (spec 6a1). The phone tab is drawn and
/// dead behind `phone_auth_enabled` (default OFF): tap -> haptic + toast.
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
  bool _phoneView = false;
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
      onClose: () => SystemNavigator.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OmranMark(size: 96),
          const SizedBox(height: 20),
          Text(
            AuthStrings.loginTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              height: 1.14,
              letterSpacing: -1.1,
              color: AuthColors.ink,
            ),
          ),
          const SizedBox(height: 30),
          _TabRow(
            flags: flags,
            phoneActive: _phoneView,
            onPhoneTap: flags.phone
                ? () => setState(() => _phoneView = !_phoneView)
                : () {},
          ),
          const SizedBox(height: 26),
          if (!_phoneView) ...[
          AuthField(
            label: AuthStrings.fieldEmail,
            hint: AuthStrings.fieldEmailHint,
            controller: _email,
            error: _emailError,
            enabled: !_loading,
            ltr: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            onChanged: (v) {
              _emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(v.trim());
              if (_emailError != null) setState(() => _emailError = null);
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          AuthField(
            label: AuthStrings.fieldPassword,
            hint: AuthStrings.fieldPasswordHint,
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
            trailing: GestureDetector(
              onTap: _loading
                  ? null
                  : () => context.push('/auth/forgot'),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  AuthStrings.actionForgot,
                  style: const TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.muted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          AuthPrimaryButton(
            label: AuthStrings.ctaLogin,
            loading: _loading,
            enabled: _emailOk && _passwordOk,
            onPressed: _login,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const SizedBox(height: 22),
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
          const SizedBox(height: 22),
          AuthFooterLine(
            question: AuthStrings.footerNoAccount,
            action: AuthStrings.footerSignup,
            onAction: () => context.push('/auth/signup'),
          ),
          ] else ...[
            _PhoneLoginBody(),
            const SizedBox(height: 20),
            AuthFooterLine(
              question: AuthStrings.footerNoAccount,
              action: AuthStrings.footerSignup,
              onAction: () => context.push('/auth/signup'),
            ),
          ],
        ],
      ),
    );
  }
}

/// 1B — phone login, drawn disabled (spec: the screen the phone tab would
/// open while phone auth is still قريبًا).
class _PhoneLoginBody extends StatelessWidget {
  static final TextEditingController _otp = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              height: 66,
              width: 112,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AuthColors.fieldDisabled,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AuthColors.fieldBorderDisabled, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 15,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: AuthColors.fieldBorderReal),
                    ),
                    child: Column(
                      children: [
                        Container(height: 5, color: const Color(0xFFCE1126)),
                        Container(height: 5, color: Colors.white),
                        Container(height: 5, color: const Color(0xFF111111)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('+20',
                      style: TextStyle(
                          fontFamily: 'IBMPlexSansArabic',
                          fontSize: 16,
                          color: AuthColors.muted)),
                  const Spacer(),
                  const Icon(Icons.keyboard_arrow_down,
                      size: 16, color: AuthColors.muted),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DisabledField(hint: AuthStrings.phoneHint),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AuthOtpRow(
          controller: _otp,
          enabled: false,
        ),
        const SizedBox(height: 28),
        const AuthPrimaryButton(
          label: AuthStrings.phoneCta,
          enabled: false,
          onPressed: null,
        ),
        const SizedBox(height: 14),
        const AuthNote(AuthStrings.phoneNote),
        const SizedBox(height: 20),
        const AuthOrDivider(),
        const SizedBox(height: 10),
        const _SocialRowStatic(),
      ],
    );
  }
}

class _DisabledField extends StatelessWidget {
  const _DisabledField({required this.hint});
  final String hint;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AuthColors.fieldDisabled,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AuthColors.fieldBorderDisabled, width: 1.5),
      ),
      alignment: AlignmentDirectional.centerStart,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(hint,
            style: const TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: 16.5,
                color: AuthColors.muted)),
      ),
    );
  }
}

class _SocialRowStatic extends StatelessWidget {
  const _SocialRowStatic();
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const [
        AuthSocialButton(provider: 'facebook', onTap: _noop),
        SizedBox(width: 12),
        AuthSocialButton(provider: 'google', onTap: _noop),
      ],
    );
  }
  static void _noop() {}
}

/// Tab row: phone right / email left in RTL, hairline + ink underline.
class _TabRow extends StatelessWidget {
  const _TabRow(
      {required this.flags,
      required this.phoneActive,
      required this.onPhoneTap});

  final AuthFlags flags;
  final bool phoneActive;
  final VoidCallback onPhoneTap;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label,
        {bool active = false, bool dimInk = false, Widget? pill}) {
      return Expanded(
        child: GestureDetector(
          onTap: active ? null : onPhoneTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 48,
            child: Column(
              children: [
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? (dimInk
                                ? AuthColors.ink.withValues(alpha: 0.5)
                                : AuthColors.ink)
                            : AuthColors.muted.withValues(alpha: 0.5),
                      ),
                    ),
                    if (pill != null) ...[const SizedBox(width: 5), pill],
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 2.5,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        height: 1.5,
                        color: AuthColors.fieldBorderReal,
                      ),
                      if (active)
                        Container(
                          height: 2.5,
                          color: AuthColors.ink,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(AuthStrings.tabPhone,
            active: phoneActive,
            dimInk: phoneActive,
            pill: phoneActive ? null : const _SoonPill()),
        tab(AuthStrings.tabEmail, active: !phoneActive),
      ],
    );
  }
}

class _SoonPill extends StatelessWidget {
  const _SoonPill();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AuthColors.pillBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          AuthStrings.tabSoon,
          style: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: AuthColors.muted,
          ),
        ),
      );
}
