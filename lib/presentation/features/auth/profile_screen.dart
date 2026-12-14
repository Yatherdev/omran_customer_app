import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import '../../../core/error_log.dart';

/// C2 final step [p14]: name + area only. Area list is pending (Q15),
/// so it is free text for now.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _areaController = TextEditingController();
  bool _loading = false;
  bool _checked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final profile = await ref.read(profileProvider.future);
    if (!mounted) return;
    if (profile != null) {
      _nameController.text = profile['full_name'] as String? ?? '';
      _phoneController.text = profile['phone'] as String? ?? '';
      _areaController.text = profile['area'] as String? ?? '';
      // Already completed signup before (e.g. reinstall): skip to home.
      final name = (profile['full_name'] as String? ?? '').trim();
      final phone = (profile['phone'] as String? ?? '').trim();
      final area = (profile['area'] as String? ?? '').trim();
      if (name.isNotEmpty && phone.isNotEmpty && area.isNotEmpty) {
        context.go('/home');
        return;
      }
    }
    setState(() => _checked = true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final area = _areaController.text.trim();
    if (name.length < 3) {
      setState(() => _error = 'اكتب اسمك كامل');
      return;
    }
    if (!RegExp(r'^01[0-9]{9}$').hasMatch(phone)) {
      setState(() => _error = 'اكتب رقم موبايل مصري صحيح (١١ رقم يبدأ بـ ٠١)');
      return;
    }
    if (area.length < 3) {
      setState(() => _error = 'اكتب عنوانك (المنطقة والشارع)');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .saveProfile(
            fullName: name,
            phone: phone,
            area: area,
          );
      ref.invalidate(profileProvider);
      if (mounted) context.go('/home');
    } catch (e) {
      logError('profile_screen._save', e);
      setState(() => _error = 'حصلت مشكلة، حاول تاني');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('كمّل حسابك')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            AppTextField(
              controller: _nameController,
              label: 'الاسم',
              hint: 'اسمك',
            ),
            const SizedBox(height: AppSpacing.x4),
            AppTextField(
              controller: _phoneController,
              label: 'رقم الموبايل',
              hint: '01xxxxxxxxx',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.x4),
            AppTextField(
              controller: _areaController,
              label: 'العنوان',
              hint: 'مثال: مدينة نصر، شارع عباس العقاد',
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.x2),
              Text(
                _error!,
                style: AppText.caption.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.x6),
            AppButton(
              label: 'متابعة',
              isLoading: _loading,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
