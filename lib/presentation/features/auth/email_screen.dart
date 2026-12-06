import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';

/// Email + password auth, alternative to phone OTP. Sign in and sign up
/// share the same screen via a segmented toggle; both land on the same
/// profile flow (handle_new_user creates the customer profile).
class EmailScreen extends ConsumerStatefulWidget {
  const EmailScreen({super.key});

  @override
  ConsumerState<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends ConsumerState<EmailScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _signUp = false;
  bool _loading = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'اكتب إيميل صحيح');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'الباسورد لازم 6 حروف على الأقل');
      return;
    }
    if (_signUp && password != _confirmController.text) {
      setState(() => _error = 'الباسورد مش متطابق');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      final res = _signUp
          ? await repo.signUpWithEmail(email, password)
          : await repo.signInWithEmail(email, password);
      if (res.session != null) {
        if (mounted) context.go('/profile');
      } else if (_signUp) {
        // Email confirmation is on: no session until the link is clicked.
        setState(() => _notice =
            'بعتنالك إيميل تأكيد - افتحه عشان تكمّل التسجيل');
      }
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (_) {
      setState(() => _error = 'حصلت مشكلة في الاتصال، حاول تاني');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _friendlyError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid_credentials')) {
      return 'الإيميل أو الباسورد مش صح';
    }
    if (msg.contains('already registered') ||
        msg.contains('already been registered')) {
      return 'الإيميل ده مسجل قبل كده - جرّب تسجيل الدخول';
    }
    if (msg.contains('weak') || msg.contains('password')) {
      return 'الباسورد ضعيف، اختار باسورد أقوى';
    }
    if (msg.contains('not confirmed') || msg.contains('email not confirmed')) {
      return 'لازم تأكّد إيميلك الأول - افتح اللينك اللي وصلك';
    }
    if (msg.contains('rate') || msg.contains('limit')) {
      return 'محاولات كتير، استنى شوية وحاول تاني';
    }
    return 'مش قادرين نسجّل دلوقتي، حاول تاني';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الدخول بالإيميل')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('تسجيل دخول')),
                ButtonSegment(value: true, label: Text('حساب جديد')),
              ],
              selected: {_signUp},
              onSelectionChanged: (s) => setState(() {
                _signUp = s.first;
                _error = null;
                _notice = null;
              }),
            ),
            const SizedBox(height: AppSpacing.x4),
            AutofillGroup(
              child: Column(
                children: [
                  AppTextField(
                    controller: _emailController,
                    label: 'الإيميل',
                    hint: 'name@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  AppTextField(
                    controller: _passwordController,
                    label: 'الباسورد',
                    hint: '••••••',
                    obscureText: true,
                    autofillHints: [
                      _signUp
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  if (_signUp) ...[
                    const SizedBox(height: AppSpacing.x4),
                    AppTextField(
                      controller: _confirmController,
                      label: 'تأكيد الباسورد',
                      hint: '••••••',
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                  ],
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.x2),
              Text(
                _error!,
                style: AppText.caption.copyWith(color: AppColors.clay700),
              ),
            ],
            if (_notice != null) ...[
              const SizedBox(height: AppSpacing.x2),
              Text(
                _notice!,
                style: AppText.caption.copyWith(color: AppColors.sage700),
              ),
            ],
            const SizedBox(height: AppSpacing.x6),
            AppButton(
              label: _signUp ? 'إنشاء الحساب' : 'دخول',
              isLoading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.x3),
            Center(
              child: TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('رجوع لرقم الموبايل'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
