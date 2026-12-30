import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

/// تسجيل الدخول — email only. Tabs, the alternate mode and
/// Facebook are removed; Google stays behind authFlagsProvider.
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
  bool _loading = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  String? _socialLoading; // 'google' | 'facebook'

  String? _passwordErrorFor(String v) =>
      v.isEmpty ? AppLocalizations.of(context).authVPasswordEmpty : null;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    _emailTouched = _passwordTouched = true;
    _emailError = emailFieldError(
      _email.text,
      l10n: AppLocalizations.of(context),
    );
    _passwordError = _passwordErrorFor(_password.text);
    setState(() {});
    return _emailError == null && _passwordError == null;
  }

  Future<void> _login() async {
    if (_loading) return;
    if (!_validate()) {
      showAuthToast(
        context,
        _emailError ??
            _passwordError ??
            uiCopy(
              AppLocalizations.of(context),
              ar: 'كمّل بياناتك.',
              en: 'Fill in your details.',
            ),
      );
      return;
    }
    setState(() {
      _loading = true;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.signInWithEmail(_email.text.trim(), _password.text);
      // success: the router gate replaces the auth stack with the shell
    } on AuthException catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e, l10n: AppLocalizations.of(context));
      String? toastMsg;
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
            toastMsg = failure.message;
        }
      });
      if (toastMsg != null) showAuthToast(context, toastMsg!);
      // Resend + route back to signup with the email filled
      if (e.message.toLowerCase().contains('email_not_confirmed')) {
        try {
          await repo.resendSignupOtp(_email.text.trim());
        } catch (e) {
          logError('login_screen._login', e);
        }
        if (mounted) {
          context.push('/auth/confirm', extra: {'email': _email.text.trim()});
        }
      }
    } catch (e) {
      if (!mounted) return;
      final msg = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
      setState(() => _loading = false);
      showAuthToast(context, msg);
    }
  }

  Future<void> _social(String provider) async {
    if (_loading || _socialLoading != null) return;
    setState(() => _socialLoading = provider);
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithProvider(
            provider == 'google'
                ? OAuthProvider.google
                : OAuthProvider.facebook,
          );
      // لو رجع من المتصفح من غير جلسة (قفل النافذة مثلًا) الزرار لازم
      // يرجع لحالته العادية، مش يفضل لودينج للأبد.
      if (!mounted) return;
      if (!ref.read(authRepositoryProvider).isSignedIn) {
        setState(() => _socialLoading = null);
      }
    } catch (e) {
      if (mounted) {
        final msg = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
        setState(() {
          _socialLoading = null;
        });
        showAuthToast(context, msg);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flags =
        ref.watch(authFlagsProvider).valueOrNull ?? AuthFlags.fallback;
    return AuthScaffold(
      head: AuthHeadline(firstLine: l10n.loginWelcome, secondLine: l10n.login),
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
            error: null,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.mail_outline_rounded,
            textInputAction: TextInputAction.next,
            onChanged: (v) {
              if (_emailTouched)
                _emailError = emailFieldError(
                  v,
                  l10n: AppLocalizations.of(context),
                );
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _emailTouched = true;
                _emailError = emailFieldError(
                  _email.text,
                  l10n: AppLocalizations.of(context),
                );
              });
            },
          ),
          const SizedBox(height: AuthDims.fieldGapLogin),
          AuthField(
            label: l10n.authPassword,
            controller: _password,
            error: null,
            obscure: true,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.lock_outline_rounded,
            hint: l10n.passwordHint,
            autofillHints: const [AutofillHints.password],
            onChanged: (v) {
              if (_passwordTouched) {
                _passwordError = _passwordErrorFor(v);
              }
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _passwordTouched = true;
                _passwordError = _passwordErrorFor(_password.text);
              });
            },
          ),
          const SizedBox(height: AuthDims.forgotGapLogin),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _loading ? null : () => context.push('/auth/forgot'),
              style: TextButton.styleFrom(
                // ٤٤ على الأقل: اللينك كان ٢٣ ارتفاع، وصعب يتلمس.
                minimumSize: const Size(0, 44),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.forgotPassword,
                style: AppText.of(
                  context,
                ).button.copyWith(color: AppColors.heading),
              ),
            ),
          ),
          const SizedBox(height: AuthDims.buttonGapLogin),
          AuthPrimaryButton(
            label: l10n.login,
            loading: _loading,
            enabled: !_loading,
            onPressed: _login,
          ),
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
            question: l10n.noAccountQuestion,
            action: l10n.createAccount,
            onAction: () => context.push('/auth/signup'),
          ),
        ],
      ),
    );
  }
}
