import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// A5 إعادة تعيين الباسورد (spec 6a6). Only works with a live recovery
/// session; without one it shows AUTH-18 and the button becomes
/// «ابعت رابط جديد» -> A3. Never a blank screen.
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
  String? _lineError;
  bool _loading = false;
  bool _ruleOk = false;

  static bool _rule(String p) =>
      p.length >= 8 &&
      p.contains(RegExp('[A-Z]')) &&
      p.contains(RegExp('[0-9]'));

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

  bool get _hasSession =>
      ref.read(authRepositoryProvider).isSignedIn;

  String? _validate() {
    final p = _newPassword.text;
    if (p.isEmpty) return AuthStrings.vPasswordChoose;
    if (p.length < 8) return AuthStrings.vPasswordShort;
    if (!_rule(p)) return AuthStrings.vPasswordWeak;
    if (_confirm.text.isEmpty) return AuthStrings.vConfirmEmpty;
    if (_confirm.text != p) return AuthStrings.vPasswordsDiffer;
    return null;
  }

  Future<void> _save() async {
    if (_loading) return;
    if (!_hasSession) {
      context.push('/auth/forgot');
      return;
    }
    final error = _validate();
    if (error != null) {
      // spec order maps each failure to its own field
      setState(() {
        if (_newPassword.text.isEmpty ||
            _newPassword.text.length < 8 ||
            !_rule(_newPassword.text)) {
          _newError = error;
        } else {
          _confirmError = error;
        }
      });
      return;
    }
    setState(() {
      _loading = true;
      _lineError = null;
    });
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.updatePassword(_newPassword.text);
      await repo.signOutOtherSessions();
      // session refreshed -> router gate swaps to the shell
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _lineError = mapAuthError(e).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSession = _hasSession;
    // Keep the expired-link gate: no session -> recover CTA + AUTH-18.
    if (!hasSession) {
      return AuthScaffold(
        onBack: () => context.go('/auth/login'),
        head: const AuthHeadline(
          firstLine: AuthStrings.resetHeadline1,
          secondLine: AuthStrings.resetHeadline2,
          subtitle: AuthStrings.resetSubtitle,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AuthDims.markGapReset),
            const AuthLockup(),
            const SizedBox(height: AuthDims.formGapReset),
            AuthPrimaryButton(
              label: AuthStrings.resetCtaRecover,
              onPressed: () => context.push('/auth/forgot'),
            ),
            const AuthLineError(AuthStrings.eLinkExpired),
          ],
        ),
      );
    }
    return AuthScaffold(
      onBack: () => context.go('/auth/login'),
      head: const AuthHeadline(
        firstLine: AuthStrings.resetHeadline1,
        secondLine: AuthStrings.resetHeadline2,
        subtitle: AuthStrings.resetSubtitle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapReset),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapReset),
          AuthField(
            controller: _newPassword,
            label: AuthStrings.newPasswordLabel,
            error: _newError,
            obscure: true,
            enabled: !_loading,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: (_) {
              if (_newError != null) setState(() => _newError = null);
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _confirm,
            label: AuthStrings.confirmPasswordLabel,
            error: _confirmError,
            obscure: true,
            showPasswordToggle: false,
            enabled: !_loading,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.newPassword],
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  _ruleOk
                      ? Icons.check_circle
                      : Icons.check_circle_outline,
                  size: 18,
                  color: _ruleOk ? AppColors.success : AppColors.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AuthStrings.passwordRule,
                    textAlign: TextAlign.start,
                    style: const TextStyle(
                      fontFamily: AppText.sans,
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.fieldLabel,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: AuthStrings.savePasswordButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _save,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const SizedBox(height: 20),
          const AuthNote(AuthStrings.resetAfterSaveNote),
        ],
      ),
    );
  }
}
