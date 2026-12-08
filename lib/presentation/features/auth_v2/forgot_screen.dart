import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth_strings.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../theme/spacing.dart';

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

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading) return;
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
      // never reveal which — confirm with the snackbar, keep the screen.
      setState(() => _loading = false);
      showAuthToast(
          context, '${AuthStrings.eForgotSentOn} ${_email.text.trim()}');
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
      head: const AuthHeadline(
        firstLine: AuthStrings.forgotHeadline1,
        secondLine: AuthStrings.forgotHeadline2,
        subtitle: AuthStrings.forgotSubtitle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapForgot),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapForgot),
          AuthEmailField(
            controller: _email,
            error: _emailError,
            enabled: !_loading,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: AppSpacing.x4),
          AuthPrimaryButton(
            label: AuthStrings.sendCodeButton,
            loading: _loading,
            enabled: !_loading,
            onPressed: _send,
          ),
          if (_lineError != null) AuthLineError(_lineError!),
          const SizedBox(height: AppSpacing.x5),
          AuthFooterLine(
            question: AuthStrings.rememberedItLine,
            action: AuthStrings.loginLink,
            onAction: () => context.push('/auth/login'),
          ),
        ],
      ),
    );
  }
}
