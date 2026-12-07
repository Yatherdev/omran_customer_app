import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';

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
  String? _lineError;
  bool _loading = false;
  bool _sent = false;
  Timer? _lockTimer;
  int _lockSeconds = 0;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _lockTimer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startLock() {
    _lockTimer?.cancel();
    setState(() {
      _sent = true;
      _lockSeconds = 60;
    });
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        _lockSeconds--;
        if (_lockSeconds <= 0) {
          _sent = false;
          t.cancel();
        }
      });
    });
  }

  Future<void> _send() async {
    if (_loading || _sent) return;
    final email = _email.text.trim();
    var ok = true;
    if (email.isEmpty) {
      _emailError = AuthStrings.vEmailEmpty;
      ok = false;
    } else if (!_emailRe.hasMatch(email)) {
      _emailError = AuthStrings.vEmailMalformed;
      ok = false;
    }
    setState(() {});
    if (!ok) return;

    setState(() {
      _loading = true;
      _lineError = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(email);
      if (!mounted) return;
      // Supabase returns success even for unregistered addresses by design;
      // never reveal which (spec 6a4).
      _startLock();
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e);
      setState(() {
        _loading = false;
        if (failure.slot == AuthErrorSlot.email) {
          _emailError = failure.message;
        } else {
          _lineError = failure.message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      onBack: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OmranMark(size: 124),
          const SizedBox(height: 24),
          Text(
            AuthStrings.forgotTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 36,
              fontWeight: FontWeight.w700,
              height: 1.14,
              letterSpacing: -1.1,
              color: AuthColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AuthStrings.forgotSub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              height: 1.72,
              color: AuthColors.label,
            ),
          ),
          const SizedBox(height: 30),
          AuthField(
            label: AuthStrings.fieldEmail,
            hint: AuthStrings.fieldEmailHint,
            controller: _email,
            error: _emailError,
            enabled: !_loading && !_sent,
            ltr: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _send(),
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
          const SizedBox(height: 32),
          AuthPrimaryButton(
            label: _sent ? AuthStrings.forgotCtaSent : AuthStrings.forgotCta,
            loading: _loading,
            enabled: !_sent,
            onPressed: _send,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          if (_sent)
            AuthNote('${AuthStrings.forgotNoteSent} ${_email.text.trim()}')
          else
            const AuthNote(AuthStrings.forgotNote),
        ],
      ),
    );
  }
}
