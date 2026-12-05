import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/inputs.dart';

const _resendSeconds = 60;

/// C2 step 2 [p14]: 6-digit SMS OTP with resend timer.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone});

  final String phone;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  bool _loading = false;
  bool _wrongCode = false;
  String? _error;
  int _resendIn = _resendSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendIn = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 1) {
        t.cancel();
        setState(() => _resendIn = 0);
      } else {
        setState(() => _resendIn--);
      }
    });
  }

  Future<void> _verify(String token) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _wrongCode = false;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).verifyOtp(widget.phone, token);
      if (mounted) context.go('/profile');
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid') || msg.contains('token') || msg.contains('otp')) {
        // Wrong code: light shake feel via error text + cleared boxes next time.
        setState(() => _wrongCode = true);
      } else {
        setState(() => _error = 'حصلت مشكلة، حاول تاني');
      }
    } catch (_) {
      setState(() => _error = 'مفيش اتصال، حاول تاني');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_resendIn > 0) return;
    try {
      await ref.read(authRepositoryProvider).sendOtp(widget.phone);
      _startTimer();
    } catch (_) {
      setState(() => _error = 'مش قادرين نبعت الكود دلوقتي');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_resendIn ~/ 60).toString().padLeft(2, '0');
    final ss = (_resendIn % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.x6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'أدخل الكود اللي وصل على ${widget.phone}',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.x6),
              OtpInput(
                enabled: !_loading,
                onCompleted: _verify,
              ),
              const SizedBox(height: AppSpacing.x4),
              if (_wrongCode)
                Text(
                  'الكود غير صحيح',
                  style: AppText.bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                )
              else if (_error != null)
                Text(
                  _error!,
                  style: AppText.bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                )
              else
                const SizedBox(height: AppSpacing.x4),
              const Spacer(),
              if (_resendIn > 0)
                Text(
                  'إعادة إرسال بعد $mm:$ss',
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                )
              else
                TextButton(
                  onPressed: _resend,
                  child: const Text('إعادة إرسال الكود'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
