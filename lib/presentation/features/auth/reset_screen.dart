import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

/// إعادة تعيين الباسورد. Only works with a live recovery
/// session; without one it shows the expired-link error and the button becomes
/// «ابعت رابط جديد» -> forgot-password screen. Never a blank screen.
class ResetScreen extends ConsumerStatefulWidget {
  const ResetScreen({super.key});

  @override
  ConsumerState<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends ConsumerState<ResetScreen> {
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  String? _newError;
  String? _confirmError;
  bool _loading = false;
  bool _ruleOk = false;
  bool _newTouched = false;
  bool _confirmTouched = false;

  // نفس قاعدة التسجيل بالظبط (٨ حروف + رقم أو رمز) — مش قاعدة تالتة.
  static bool _rule(String p) => passwordRuleOk(p);

  String? _newErrorFor(String v) {
    if (v.isEmpty) return AppLocalizations.of(context).authVPasswordChoose;
    if (v.length < 8) return AppLocalizations.of(context).authVPasswordShort;
    if (!_rule(v)) return AppLocalizations.of(context).authVPasswordWeak;
    return null;
  }

  String? _confirmErrorFor(String v) {
    if (v.isEmpty) return AppLocalizations.of(context).authVConfirmEmpty;
    if (v != _newPassword.text) return AppLocalizations.of(context).authVPasswordsDiffer;
    return null;
  }

  @override
  void initState() {
    super.initState();
    _newPassword.addListener(() {
      final ok = _rule(_newPassword.text);
      if (ok != _ruleOk) setState(() => _ruleOk = ok);
    });
  }

  @override
  void dispose() {
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _hasSession => ref.read(authRepositoryProvider).isSignedIn;

  bool _validate() {
    _newTouched = _confirmTouched = true;
    _newError = _newErrorFor(_newPassword.text);
    _confirmError = _confirmErrorFor(_confirm.text);
    setState(() {});
    return _newError == null && _confirmError == null;
  }

  Future<void> _save() async {
    if (_loading) return;
    if (!_hasSession) {
      context.push('/auth/forgot');
      return;
    }
    if (!_validate()) {
      showAuthToast(
        context,
        _newError ??
            _confirmError ??
            uiCopy(
              AppLocalizations.of(context),
              ar: 'راجع كلمة السر.',
              en: 'Check your password.',
            ),
      );
      return;
    }
    setState(() {
      _loading = true;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.updatePassword(_newPassword.text);
      await repo.signOutOtherSessions();
      // session refreshed -> router gate swaps to the shell
    } catch (e) {
      if (!mounted) return;
      final msg = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
      setState(() => _loading = false);
      showAuthToast(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSession = _hasSession;
    // Keep the expired-link gate: no session -> recover CTA + AUTH-18.
    if (!hasSession) {
      return AuthScaffold(
        onBack: () => context.go('/auth/login'),
        head: AuthHeadline(
          firstLine: AppLocalizations.of(context).authResetHeadline1,
          secondLine: AppLocalizations.of(context).authResetHeadline2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AuthDims.markGapReset),
            const AuthLockup(),
            const SizedBox(height: AuthDims.formGapReset),
            AuthPrimaryButton(
              label: AppLocalizations.of(context).authResetCtaRecover,
              onPressed: () => context.push('/auth/forgot'),
            ),
            const AuthLineError(AuthStrings.eLinkExpired),
          ],
        ),
      );
    }
    return AuthScaffold(
      onBack: () => context.go('/auth/login'),
      head: AuthHeadline(
        firstLine: AppLocalizations.of(context).authResetHeadline1,
        secondLine: AppLocalizations.of(context).authResetHeadline2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapReset),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapReset),
          AuthField(
            controller: _newPassword,
            label: AppLocalizations.of(context).authNewPasswordLabel,
            error: null,
            obscure: true,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.lock_outline_rounded,
            hint: AppLocalizations.of(context).authFieldPasswordHintSignup,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: (_) {
              if (_newTouched) _newError = _newErrorFor(_newPassword.text);
              // التأكيد بيعتمد على قيمة الباسورد الجديد
              if (_confirmTouched) {
                _confirmError = _confirmErrorFor(_confirm.text);
              }
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _newTouched = true;
                _newError = _newErrorFor(_newPassword.text);
              });
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _confirm,
            label: AppLocalizations.of(context).authConfirmPasswordLabel,
            error: null,
            obscure: true,
            showPasswordToggle: false,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.lock_outline_rounded,
            hint: AppLocalizations.of(context).authConfirmPasswordHint,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: (_) {
              if (_confirmTouched) {
                _confirmError = _confirmErrorFor(_confirm.text);
              }
              setState(() {});
            },
            onFocusChange: (hasFocus) {
              if (hasFocus) return;
              setState(() {
                _confirmTouched = true;
                _confirmError = _confirmErrorFor(_confirm.text);
              });
            },
          ),
          const SizedBox(height: AppSpace.x4),
          Container(
            padding: const EdgeInsets.all(AuthDims.cardPad),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  _ruleOk ? Icons.check_circle : Icons.check_circle_outline,
                  size: AuthDims.iconMd,
                  color: _ruleOk ? AppColors.success : AppColors.success,
                ),
                const SizedBox(width: AppSpace.x2),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).authPasswordRule,
                    textAlign: TextAlign.start,
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.fieldLabel),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x5),
          AuthPrimaryButton(
            label: AppLocalizations.of(context).authSavePasswordButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _save,
          ),
          const SizedBox(height: AppSpace.x5),
          AuthNote(AppLocalizations.of(context).authResetAfterSaveNote),
        ],
      ),
    );
  }
}
