import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';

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
    return AuthScaffold(
      // back goes to A1, not the email client (6a6)
      onBack: () => context.go('/auth/login'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OmranMark(size: 104),
          const SizedBox(height: 22),
          Text(
            AuthStrings.resetTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 35,
              fontWeight: FontWeight.w700,
              height: 1.14,
              letterSpacing: -1.1,
              color: AuthColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AuthStrings.resetSub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              height: 1.72,
              color: AuthColors.label,
            ),
          ),
          const SizedBox(height: 28),
          AuthField(
            label: AuthStrings.resetFieldNew,
            controller: _newPassword,
            error: _newError,
            obscure: true,
            enabled: !_loading,
            onChanged: (_) {
              if (_newError != null) setState(() => _newError = null);
            },
          ),
          const SizedBox(height: 16),
          AuthField(
            label: AuthStrings.resetFieldConfirm,
            controller: _confirm,
            error: _confirmError,
            obscure: true,
            showPasswordToggle: false,
            enabled: !_loading,
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _ruleOk
                      ? AuthColors.tickBg
                      : AuthColors.tickBg,
                ),
                child: _ruleOk
                    ? const Icon(Icons.check,
                        size: 9, color: AuthColors.tick)
                    : null,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  AuthStrings.resetRule,
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: AuthColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          AuthPrimaryButton(
            label: hasSession ? AuthStrings.resetCta : AuthStrings.resetCtaRecover,
            loading: _loading,
            onPressed: _save,
          ),
          if (!hasSession)
            const AuthLineError(AuthStrings.eLinkExpired)
          else if (_lineError != null)
            AuthLineError(_lineError!),
        ],
      ),
    );
  }
}
