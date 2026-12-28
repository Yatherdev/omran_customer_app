import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_failure.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/auth_strings.dart';
import '../../../core/phone.dart';
import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

/// Final signup step: name + phone + area, drawn with the same auth frame as
/// sign-up. Area list is pending (Q15), so it is free text for now.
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
  String? _nameError;
  String? _phoneError;
  String? _areaError;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final repo = ref.read(authRepositoryProvider);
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
    // اللي داخل بجوجل اسمه بييجي مع الجلسة: بنملا الخانة بيه عشان ما
    // يكتبهوش تاني، ولو كتب حاجة بتاعته هي اللي تتحفظ.
    if (_nameController.text.trim().isEmpty) {
      final providerName = repo.providerDisplayName;
      if (providerName != null) _nameController.text = providerName;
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
    // الرقم بيتطبّع قبل التحقق: الكيبورد العربي بيكتب ٠١٢، والرقم بيتحفظ
    // لاتيني عشان الورشة تقدر تتصل وتفتح واتساب.
    final phone = phoneForSave(_phoneController.text);
    final area = _areaController.text.trim();
    setState(() {
      _nameError =
          name.length < 3 ? AppLocalizations.of(context).profileNameHint : null;
      _phoneError = !isValidEgyptianMobile(phone)
          ? AppLocalizations.of(context).profilePhoneHint
          : null;
      _areaError = area.length < 3
          ? AppLocalizations.of(context).profileAddressHint
          : null;
    });
    if (_nameError != null || _phoneError != null || _areaError != null) {
      return;
    }
    setState(() => _loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .saveProfile(
            fullName: name,
            phone: phone,
            area: area,
          );
      // الراوتر بيقفل /profile لحد ما name+phone+area يوصلوا في
      // profileProvider. لو نقلنا قبل ما القراءة ترجع، الـredirect لسه شايف
      // البروفايل ناقص ويرجّع العميل لنفس الشاشة (ضغطتين بدل واحدة).
      try {
        ref.invalidate(profileProvider);
        await ref.read(profileProvider.future);
      } catch (e) {
        // فشل القراءة ميمنعش: الـredirect نفسه بيسيب العميل يعدّي لو
        // البروفايل مش مقروء.
        logError('profile_screen._save.refresh', e);
      }
      if (!mounted) return;
      // اللي داخل بجوجل بيكمّل بياناته الأول وبعدها بيشوف شاشة الترحيب،
      // واللي داخل بإيميل بيمشي على الرئيسية زي ما هو.
      if (ref.read(authRepositoryProvider).isSocialSession) {
        context.go('/auth/success');
      } else {
        context.go('/home');
      }
    } catch (e) {
      logError('profile_screen._save', e);
      if (mounted) {
        showAuthToast(
            context, failureFrom(e, operation: 'save_profile').message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return AuthScaffold(
      head: AuthHeadline(
        firstLine: AppLocalizations.of(context).completeAccount,
        secondLine: AppLocalizations.of(context).toStart,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AuthDims.markGapSignup),
          const AuthLockup(),
          const SizedBox(height: AuthDims.formGapSignup),
          AuthTagline(
            line1: AppLocalizations.of(context).letsReachYou,
            line2: AppLocalizations.of(context).profileSubtitle,
          ),
          const SizedBox(height: AuthDims.taglineGapSignup),
          AuthField(
            controller: _nameController,
            label: AuthStrings.nameLabel,
            error: _nameError,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.person_outline_rounded,
            hint: AuthStrings.fieldNameHint,
            textInputAction: TextInputAction.next,
            onFocusChange: (f) {
              if (!f && _nameError != null) {
                setState(() => _nameError = null);
              }
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _phoneController,
            label: AppLocalizations.of(context).docMobile,
            error: _phoneError,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.phone_iphone_rounded,
            hint: AppLocalizations.of(context).phoneExample,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onFocusChange: (f) {
              if (!f && _phoneError != null) {
                setState(() => _phoneError = null);
              }
            },
          ),
          const SizedBox(height: AuthDims.fieldGap),
          AuthField(
            controller: _areaController,
            label: AppLocalizations.of(context).docAddress,
            error: _areaError,
            enabled: !_loading,
            showLabel: false,
            prefixIcon: Icons.location_on_outlined,
            hint: AppLocalizations.of(context).areaStreetHint,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            onFocusChange: (f) {
              if (!f && _areaError != null) {
                setState(() => _areaError = null);
              }
            },
          ),
          const SizedBox(height: AppSpace.x4),
          AuthPrimaryButton(
            label: AppLocalizations.of(context).saveAndContinue,
            loading: _loading,
            enabled: !_loading,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
