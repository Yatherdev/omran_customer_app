import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../core/formatters.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';

/// A4 تأكيد الإيميل (spec 6a5). Six-digit code, auto-submit on the sixth
/// digit after 120 ms, 60 s resend countdown stored as a deadline (not
/// remaining seconds) so backgrounding does not pause it.
class ConfirmScreen extends ConsumerStatefulWidget {
  const ConfirmScreen({super.key, required this.email, this.name});

  final String email;
  final String? name;

  @override
  ConsumerState<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends ConsumerState<ConfirmScreen> {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  bool _loading = false;
  bool _otpError = false;
  String? _otpErrorText;
  String? _lineError;

  // Countdown: the deadline, not the remaining seconds (10c).
  // Displays ٠٠:٥٩ -> ٠٠:٠٠ per spec.
  static const _resendSeconds = 59;
  late DateTime _deadline;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _restartCountdown();
    // first cell focused + keyboard opens with the screen (6a5)
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _codeFocus.requestFocus());
  }

  void _restartCountdown() {
    _deadline = DateTime.now().add(const Duration(seconds: _resendSeconds));
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  int get _remainingSeconds {
    final d = _deadline.difference(DateTime.now()).inSeconds;
    return d < 0 ? 0 : d;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _onCodeChanged(String v) {
    if (_otpError) {
      setState(() {
        _otpError = false;
        _otpErrorText = null;
      });
    }
  }

  Future<void> _submit() async {
    final token = _code.text;
    if (_loading) return;
    if (token.length < 6) {
      setState(() {
        _otpError = true;
        _otpErrorText = AuthStrings.confirmIncomplete;
      });
      return;
    }
    setState(() {
      _loading = true;
      _otpError = false;
      _otpErrorText = null;
      _lineError = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyEmailOtp(widget.email, token);
      // session created -> router gate swaps to the shell
    } catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e);
      setState(() {
        _loading = false;
        _code.clear();
        _codeFocus.requestFocus();
        if (failure.slot == AuthErrorSlot.otp) {
          _otpError = true;
          _otpErrorText = failure.message;
        } else {
          _lineError = failure.message;
        }
      });
    }
  }

  Future<void> _resend() async {
    if (_remainingSeconds > 0 || _loading) return;
    try {
      await ref.read(authRepositoryProvider).resendSignupOtp(widget.email);
      _restartCountdown();
    } catch (e) {
      if (mounted) setState(() => _lineError = mapAuthError(e).message);
    }
  }

  /// «غيّر الإيميل»: back to A2 with name+email kept, password emptied.
  void _changeEmail() {
    context.pushReplacement('/auth/signup',
        extra: {'email': widget.email, 'name': widget.name});
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remainingSeconds;
    final mm = (remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (remaining % 60).toString().padLeft(2, '0');
    final countdown = toArabicDigits('$mm:$ss');

    return AuthScaffold(
      onBack: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OmranMark(size: 112),
          const SizedBox(height: 24),
          Text(
            AuthStrings.confirmTitle,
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
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: 14.5,
                fontWeight: FontWeight.w400,
                height: 1.72,
                color: AuthColors.label,
              ),
              children: [
                const TextSpan(text: '${AuthStrings.confirmSubPrefix} '),
                TextSpan(
                  text: widget.email,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          AuthOtpRow(
            controller: _code,
            focusNode: _codeFocus,
            error: _otpError,
            enabled: !_loading,
            autofocus: true,
            onChanged: _onCodeChanged,
            onCompleted: () {
              // auto-submit 120 ms after the sixth digit, with the button
              // already showing loading (6a5)
              Future.delayed(const Duration(milliseconds: 120), _submit);
            },
          ),
          if (_otpErrorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(
                _otpErrorText!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  height: 1.65,
                  color: AuthColors.error,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: remaining > 0
                    ? Text(
                        '${AuthStrings.confirmResendIn} $countdown',
                        style: const TextStyle(
                          fontFamily: 'IBMPlexSansArabic',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: AuthColors.muted,
                        ),
                      )
                    : GestureDetector(
                        onTap: _resend,
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            AuthStrings.confirmResend,
                            style: TextStyle(
                              fontFamily: 'IBMPlexSansArabic',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AuthColors.ink,
                            ),
                          ),
                        ),
                      ),
              ),
              GestureDetector(
                onTap: _changeEmail,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: Text(
                    AuthStrings.confirmChange,
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.label,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          AuthPrimaryButton(
            label: AuthStrings.confirmCta,
            loading: _loading,
            onPressed: _submit,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const AuthNote(AuthStrings.confirmNote),
        ],
      ),
    );
  }
}
