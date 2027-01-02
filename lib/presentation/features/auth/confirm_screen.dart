import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../core/formatters.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';

/// تأكيد الإيميل. Six-digit code, auto-submit on the sixth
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

  // Countdown: the deadline, not the remaining seconds (10c).
  // Displays ٠٠:٥٩ -> ٠٠:٠٠.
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
      // الرسالة توست، ومفيش نص خطأ تحت الخانات.
      showAuthToast(context, AppLocalizations.of(context).authConfirmIncomplete);
      return;
    }
    setState(() {
      _loading = true;
      _otpError = false;
      _otpErrorText = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyEmailOtp(widget.email, token);
      // confirmed -> the success screen, stack cleared
      if (mounted) {
        context.go('/auth/success', extra: widget.email);
      }
    } catch (e) {
      if (!mounted) return;
      final failure = mapAuthError(e, l10n: AppLocalizations.of(context));
      String? toastMsg;
      setState(() {
        _loading = false;
        _code.clear();
        _codeFocus.requestFocus();
        if (failure.slot == AuthErrorSlot.otp) {
          _otpError = true;
          _otpErrorText = failure.message;
        } else {
          toastMsg = failure.message;
        }
      });
      if (toastMsg != null) showAuthToast(context, toastMsg!);
    }
  }

  Future<void> _resend() async {
    if (_remainingSeconds > 0 || _loading) return;
    try {
      await ref.read(authRepositoryProvider).resendSignupOtp(widget.email);
      _restartCountdown();
    } catch (e) {
      if (mounted) showAuthToast(context, mapAuthError(e, l10n: AppLocalizations.of(context)).message);
    }
  }

  /// «غيّر الإيميل»: back to signup with name+email kept, password emptied.
  void _changeEmail() {
    context.pushReplacement('/auth/signup',
        extra: {'email': widget.email, 'name': widget.name});
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remainingSeconds;
    final mm = (remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (remaining % 60).toString().padLeft(2, '0');
    final countdown =
        AppFormats.of(AppLocalizations.of(context).localeName).digits('$mm:$ss');

    return AuthScaffold(
      onBack: () => context.pop(),
      head: AuthHeadline(
        firstLine: AppLocalizations.of(context).authConfirmHeadline1,
        secondLine: AppLocalizations.of(context).authConfirmHeadline2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapConfirm),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapConfirm),
          AuthOtpRow(
            controller: _code,
            focusNode: _codeFocus,
            error: false,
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
              padding: const EdgeInsets.only(top: AuthDims.gapXs),
              child: Text(
                _otpErrorText!,
                textAlign: TextAlign.center,
style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.error),
              ),
            ),
          const SizedBox(height: AppSpace.x5),
          Center(
            child: remaining > 0
                ? Text(
                    '${AppLocalizations.of(context).authResendWaiting} $countdown',
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint),
                  )
                : TextButton(
                    onPressed: _resend,
                    child: Text(
                      AppLocalizations.of(context).authResendNow,
style: AppText.of(context).button.copyWith(color: AppColors.heading),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpace.x5),
          AuthPrimaryButton(
            label: AppLocalizations.of(context).authConfirmButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpace.x5),
          AuthFooterLine(
            question: AppLocalizations.of(context).authRememberedItLine,
            action: AppLocalizations.of(context).authLoginLink,
            onAction: () => context.push('/auth/login'),
          ),
          const SizedBox(height: AppSpace.x2),
          Center(
            child: TextButton(
              onPressed: _changeEmail,
              child: Text(
                AuthStrings.changeEmail,
style: AppText.of(context).button.copyWith(color: AppColors.faint),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
