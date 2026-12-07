import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import 'account_scaffold.dart';

/// بياناتي [spec 12c]: name, phone (OTP-gated change), email, birth date.

class AccountDetailsScreen extends ConsumerStatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  ConsumerState<AccountDetailsScreen> createState() =>
      _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  DateTime? _birthDate;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;
  String? _initialName;
  String? _initialEmail;
  DateTime? _initialBirth;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await ref.read(profileProvider.future);
    if (!mounted) return;
    _name.text = p?['full_name'] as String? ?? '';
    _email.text = p?['email'] as String? ?? '';
    _birthDate = DateTime.tryParse(p?['birth_date'] as String? ?? '');
    _initialName = _name.text;
    _initialEmail = _email.text;
    _initialBirth = _birthDate;
    setState(() => _loading = false);
  }

  void _markDirty() {
    if (!_dirty &&
        (_name.text != _initialName ||
            _email.text != _initialEmail ||
            _birthDate != _initialBirth)) {
      setState(() => _dirty = true);
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1990),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _dirty = true;
      });
    }
  }

  String? _validate() {
    final name = _name.text.trim();
    if (name.length < 3 || name.length > 40) return 'مطلوب';
    final email = _email.text.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'اكتب إيميل صحيح';
    }
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).saveAccountDetails(
            fullName: _name.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            birthDateIso: _birthDate == null
                ? null
                : DateFormat('yyyy-MM-dd').format(_birthDate!),
          );
      ref.invalidate(profileProvider);
      _initialName = _name.text;
      _initialEmail = _email.text;
      _initialBirth = _birthDate;
      setState(() {
        _dirty = false;
        _saving = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تم الحفظ')));
      }
    } catch (_) {
      setState(() {
        _saving = false;
        _error = 'حصلت مشكلة، حاول تاني';
      });
    }
  }

  /// Phone change is OTP-gated: request a code on the new number, then
  /// verify it before saving. Never stores an unverified number.
  Future<void> _changePhone() async {
    final controller = TextEditingController();
    final repo = ref.read(authRepositoryProvider);
    final phone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رقم موبايل جديد'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(hintText: '01xxxxxxxxx'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('ابعت الكود'),
          ),
        ],
      ),
    );
    if (phone == null || phone.isEmpty || !mounted) return;

    try {
      await repo.requestPhoneChange(phone);
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_authError(e))),
        );
      }
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
      return;
    }

    if (!mounted) return;

    // Code entry dialog.
    final codeController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('كود التحقق'),
        content: TextField(
          controller: codeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(hintText: '••••••'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, codeController.text.trim()),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;
    try {
      await repo.confirmPhoneChange(phone, code);
      ref.invalidate(profileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تغيير الرقم')),
        );
      }
    } on AuthException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الكود غير صحيح')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    }
  }

  static String _authError(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('phone_provider_disabled') ||
        m.contains('unsupported phone provider')) {
      return 'خدمة الرسائل لسه متفعّلةش عند الإدارة';
    }
    return 'مش قادرين نبعت الكود دلوقتي';
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final phone = (profile?['phone'] as String?) ?? '';
    final birthLabel = _birthDate == null
        ? 'اختار تاريخ الميلاد'
        : DateFormat('d MMMM y', 'ar').format(_birthDate!);

    return AccountScaffold(
      title: 'بياناتي',
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppButton(
            label: 'حفظ',
            isLoading: _saving,
            onPressed: _dirty && !_loading ? _save : null,
          ),
        ),
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                AccountCard(
                  child: Column(
                    children: [
                      AppTextField(
                        controller: _name,
                        label: 'الاسم',
                        hint: 'اسمك',
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpacing.x4),
                      // Phone row with تغيير chip; helper line below.
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('رقم الموبايل',
                                        style: AppText.bodyMedium),
                                    const SizedBox(height: AppSpacing.x1),
                                    Text(
                                      phone.isEmpty ? '-' : phone,
                                      style: AppText.body,
                                    ),
                                  ],
                                ),
                              ),
                              ActionChip(
                                label: const Text('تغيير'),
                                onPressed: _changePhone,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.x1),
                          Text(
                            'التغيير يتم بكود يتحط على الرقم الجديد.',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x4),
                      AppTextField(
                        controller: _email,
                        label: 'الإيميل',
                        hint: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpacing.x4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('تاريخ الميلاد', style: AppText.bodyMedium),
                          const SizedBox(height: AppSpacing.x1),
                          InkWell(
                            onTap: _pickBirthDate,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.x3,
                                vertical: AppSpacing.x3,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.border),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.button),
                              ),
                              child: Text(
                                birthLabel,
                                style: AppText.body.copyWith(
                                  color: _birthDate == null
                                      ? AppColors.oak500
                                      : AppColors.deepText,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.x2),
                        Text(
                          _error!,
                          style: AppText.caption
                              .copyWith(color: AppColors.clay700),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

