import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/app_links.dart';
import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

/// إنشاء حساب. Mandatory: no customer reaches the app
/// without an account. Three fields, one walnut button, social row, terms.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, this.initialEmail, this.initialName});

  /// Pre-populated when returning from «غيّر الإيميل» (name+email kept,
  /// password always empty).
  final String? initialEmail;
  final String? initialName;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _confirm;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  bool _loading = false;
  bool _nameTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _confirmTouched = false;
  String? _socialLoading; // 'google'

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    _email = TextEditingController(text: widget.initialEmail ?? '');
    _password = TextEditingController();
    _confirm = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _nameErrorFor(String v) {
    final n = v.trim();
    if (n.isEmpty) return AppLocalizations.of(context).authVNameEmpty;
    if (n.length < 2) return AppLocalizations.of(context).authVNameShort;
    return null;
  }

  String? _passwordErrorFor(String v) {
    if (v.isEmpty) return AppLocalizations.of(context).authVPasswordChoose;
    if (v.length < 8) return AppLocalizations.of(context).authVPasswordShort;
    if (!passwordRuleOk(v)) return AppLocalizations.of(context).authVPasswordWeak;
    return null;
  }

  String? _confirmErrorFor(String v) {
    if (v.isEmpty) return AppLocalizations.of(context).authVConfirmEmpty;
    if (v != _password.text) return AppLocalizations.of(context).authVPasswordsDiffer;
    return null;
  }

  bool _validate() {
    _nameTouched = _emailTouched = _passwordTouched = _confirmTouched = true;
    _nameError = _nameErrorFor(_name.text);
    _emailError = emailFieldError(
      _email.text,
      l10n: AppLocalizations.of(context),
    );
    _passwordError = _passwordErrorFor(_password.text);
    _confirmError = _confirmErrorFor(_confirm.text);
    setState(() {});
    return _nameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _confirmError == null;
  }

  Future<void> _signup() async {
    if (_loading) return;
    if (!_validate()) {
      showAuthToast(
        context,
        _nameError ??
            _emailError ??
            _passwordError ??
            _confirmError ??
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
      final res = await repo.signUpWithEmail(
        _email.text.trim(),
        _password.text,
        fullName: _name.text.trim(),
      );
      if (!mounted) return;
      // تأكيد الإيميل متقفل من Supabase — أي إيميل يدخل على طول.
      // لو الـ session=null (تأكيد مفتوح على السيرفر) نحاول sign-in تلقائي؛
      // لو فشل نرجع لشاشة الـ OTP كـ fallback.
      if (res.session == null) {
        try {
          final signIn = await repo.signInWithEmail(
            _email.text.trim(),
            _password.text,
          );
          if (!mounted) return;
          if (signIn.session != null) {
            context.go('/auth/success', extra: _email.text.trim());
            return;
          }
        } catch (e) {
          logError('signup_screen._signup', e);
          // fall through to OTP confirm screen
        }
        if (!mounted) return;
        context.pushReplacement(
          '/auth/confirm',
          extra: {'email': _email.text.trim(), 'name': _name.text.trim()},
        );
        return;
      }
      // session != null (confirm email off): straight to the success screen,
      // stack cleared so back can't return to signup
      if (mounted) {
        context.go('/auth/success', extra: _email.text.trim());
      }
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
          case AuthErrorSlot.newPassword:
            _passwordError = failure.message;
          case AuthErrorSlot.otp:
          case AuthErrorSlot.none:
            toastMsg = failure.message;
        }
      });
      if (toastMsg != null) showAuthToast(context, toastMsg!);
      // user_already_exists after a successful signup means the account
      // exists and the person is mid-confirmation -> confirm screen, not an error.
      if (e.message.toLowerCase().contains('already')) {
        context.push(
          '/auth/confirm',
          extra: {'email': _email.text.trim(), 'name': _name.text.trim()},
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
      setState(() => _loading = false);
      showAuthToast(context, msg);
    }
  }

  /// نفس زرار جوجل اللي في شاشة الدخول: بيفتح المتصفح ويرجع بلينك
  /// omran://auth/callback، وبعدها الجلسة بتبدأ و«كمّل حسابك» بتفتح.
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
      if (!mounted) return;
      if (!ref.read(authRepositoryProvider).isSignedIn) {
        setState(() => _socialLoading = null);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
      setState(() => _socialLoading = null);
      showAuthToast(context, msg);
    }
  }

  /// بيفتح سياسة الخصوصية في المتصفح، ولو الفتح فشل بيقول للعميل.
  Future<void> _openPrivacy(BuildContext context) async {
    if (await openPrivacyPolicy()) return;
    if (!context.mounted) return;
    showOmranToast(context, AppLocalizations.of(context).privacyOpenFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flags =
        ref.watch(authFlagsProvider).valueOrNull ?? AuthFlags.fallback;
    void revalidate(String which) => setState(() {
      if (which == 'name' && _nameTouched) {
        _nameError = _nameErrorFor(_name.text);
      }
      if (which == 'email' && _emailTouched) {
        _emailError = emailFieldError(
          _email.text,
          l10n: AppLocalizations.of(context),
        );
      }
      if (which == 'password' && _passwordTouched) {
        _passwordError = _passwordErrorFor(_password.text);
        // التأكيد بيعتمد على قيمة الباسورد
        if (_confirmTouched) {
          _confirmError = _confirmErrorFor(_confirm.text);
        }
      }
      if (which == 'confirm' && _confirmTouched) {
        _confirmError = _confirmErrorFor(_confirm.text);
      }
    });

    void blur(String which) => setState(() {
      if (which == 'name') {
        _nameTouched = true;
        _nameError = _nameErrorFor(_name.text);
      }
      if (which == 'email') {
        _emailTouched = true;
        _emailError = emailFieldError(
          _email.text,
          l10n: AppLocalizations.of(context),
        );
      }
      if (which == 'password') {
        _passwordTouched = true;
        _passwordError = _passwordErrorFor(_password.text);
        if (_confirmTouched) {
          _confirmError = _confirmErrorFor(_confirm.text);
        }
      }
      if (which == 'confirm') {
        _confirmTouched = true;
        _confirmError = _confirmErrorFor(_confirm.text);
      }
    });

    return AuthScaffold(
      head: AuthHeadline(
        firstLine: l10n.signupWelcome,
        secondLine: l10n.createAccount,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapSignup),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapSignup),
          const AuthTagline(),
          const SizedBox(height: AuthDims.taglineGapSignup),
          AuthField(
            controller: _name,
            label: l10n.name,
            error: null,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.person_outline_rounded,
            hint: l10n.name,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.name],
            onChanged: (_) => revalidate('name'),
            onFocusChange: (f) {
              if (!f) blur('name');
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthEmailField(
            controller: _email,
            error: null,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.mail_outline_rounded,
            onChanged: (_) => revalidate('email'),
            onFocusChange: (f) {
              if (!f) blur('email');
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _password,
            label: l10n.authPassword,
            error: null,
            obscure: true,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.lock_outline_rounded,
            hint: l10n.passwordHint,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onSubmitted: (_) => _signup(),
            onChanged: (_) => revalidate('password'),
            onFocusChange: (f) {
              if (!f) blur('password');
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _confirm,
            label: l10n.confirmPassword,
            error: null,
            obscure: true,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.lock_outline_rounded,
            hint: l10n.confirmPassword,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onSubmitted: (_) => _signup(),
            onChanged: (_) => revalidate('confirm'),
            onFocusChange: (f) {
              if (!f) blur('confirm');
            },
          ),
          const SizedBox(height: AppSpace.x4),
          AuthPrimaryButton(
            label: l10n.createAccount,
            loading: _loading,
            enabled: !_loading,
            onPressed: _signup,
          ),
          if (flags.google) ...[
            const SizedBox(height: AuthDims.fieldGap),
            const AuthOrDivider(),
            const SizedBox(height: AuthDims.socialGapLogin),
            AuthSocialButton(
              provider: 'google',
              loading: _socialLoading == 'google',
              onTap: _loading ? () {} : () => _social('google'),
            ),
          ],
          const SizedBox(height: AppSpace.x4),
          AuthTermsLine(
            onTerms: () => context.push('/account/legal/terms'),
            // سياسة الخصوصية بتفتح الصفحة المنشورة، عشان تفضل نفس النسخة
            // اللي على النت واللي جوه التطبيق.
            onPrivacy: () => _openPrivacy(context),
          ),
          const SizedBox(height: AppSpace.x5),
          AuthFooterLine(
            question: l10n.noAccountQuestion,
            action: l10n.login,
            onAction: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
