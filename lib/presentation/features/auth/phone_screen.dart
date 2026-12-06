import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';

/// C2 step 1 [p14]: Egypt (+20) phone entry, then send the OTP.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Normalizes an Egyptian mobile number to E.164 (+20...).
  /// Accepts 01xxxxxxxxx, 1xxxxxxxxx, or an already-prefixed +20/0020 number.
  static String? normalizeEgyptianPhone(String input) {
    var digits = input.replaceAll(RegExp('[^0-9]'), '');
    if (digits.startsWith('0020')) digits = digits.substring(2);
    if (digits.startsWith('20') && digits.length == 12) {
      return '+$digits';
    }
    if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (digits.startsWith('1') && digits.length == 10) {
      return '+20$digits';
    }
    return null;
  }

  Future<void> _send() async {
    final phone = normalizeEgyptianPhone(_controller.text);
    if (phone == null) {
      setState(() => _error = 'رقم الموبايل غير صحيح');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendOtp(phone);
      if (mounted) context.push('/otp', extra: phone);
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
    if (msg.contains('phone_provider_disabled') ||
        msg.contains('unsupported phone provider')) {
      return 'خدمة الرسائل لسه متفعّلةش عند الإدارة';
    }
    if (msg.contains('rate') || msg.contains('limit')) {
      return 'محاولات كتير، استنى شوية وحاول تاني';
    }
    return 'مش قادرين نبعت الكود دلوقتي، حاول تاني';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text('رقم الموبايل', style: AppText.section),
            const SizedBox(height: AppSpacing.x1),
            Text(
              'هنبعتلك كود تأكيد برسالة',
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.x3),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x3,
                      vertical: AppSpacing.x3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text('+20', style: AppText.bodyMedium),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      style: AppText.bodyMedium,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        hintText: '1xx xxx xxxx',
                        errorText: null,
                      ),
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.x2),
              Text(_error!, style: AppText.caption.copyWith(color: AppColors.clay700)),
            ],
            const SizedBox(height: AppSpacing.x6),
            AppButton(
              label: 'إرسال الكود',
              isLoading: _loading,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.x2),
            Center(
              child: TextButton(
                onPressed: () => context.push('/email'),
                child: const Text('سجّل بالإيميل بدل كده'),
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              'بياناتك بتتستخدم لتجهيز عرض السعر والتواصل معاك فقط',
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
