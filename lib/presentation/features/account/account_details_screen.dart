import '../../../core/formatters.dart';
import '../../../core/app_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/auth_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';
import '../../../core/phone.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';

/// بياناتي: name, phone, area, email, birth date.

class AccountDetailsScreen extends ConsumerStatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  ConsumerState<AccountDetailsScreen> createState() =>
      _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _area = TextEditingController();
  final _email = TextEditingController();
  DateTime? _birthDate;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;
  String? _initialName;
  String? _initialPhone;
  String? _initialArea;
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
    _phone.dispose();
    _area.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await ref.read(profileProvider.future);
    if (!mounted) return;
    _name.text = p?['full_name'] as String? ?? '';
    _phone.text = p?['phone'] as String? ?? '';
    _area.text = p?['area'] as String? ?? '';
    _email.text = p?['email'] as String? ?? '';
    _birthDate = DateTime.tryParse(p?['birth_date'] as String? ?? '');
    _initialName = _name.text;
    _initialPhone = _phone.text;
    _initialArea = _area.text;
    _initialEmail = _email.text;
    _initialBirth = _birthDate;
    setState(() => _loading = false);
  }

  void _markDirty() {
    final dirty =
        _name.text != _initialName ||
        _phone.text != _initialPhone ||
        _area.text != _initialArea ||
        _email.text != _initialEmail ||
        _birthDate != _initialBirth;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1990),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _birthDate = picked;
        _dirty = true;
      });
    }
  }

  String? _validate() {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.length < 3) return l10n.profileNameRequired;
    // نفس تطبيع «كمّل حسابك»: أرقام عربي-هندية أو مسافات بتتحول لرقم
    // لاتيني واحد قبل التحقق وقبل الحفظ.
    final phone = phoneForSave(_phone.text);
    if (!isValidEgyptianMobile(phone)) {
      return l10n.profilePhoneRequired;
    }
    final area = _area.text.trim();
    if (area.length < 3) return l10n.profileAreaRequired;
    final email = _email.text.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return l10n.profileEmailRequired;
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
      await ref
          .read(authRepositoryProvider)
          .saveAccountDetails(
            fullName: _name.text.trim(),
            phone: phoneForSave(_phone.text),
            area: _area.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            birthDateIso: _birthDate == null
                ? null
                : DateFormat('yyyy-MM-dd').format(_birthDate!),
          );
      ref.invalidate(profileProvider);
      _initialName = _name.text;
      _initialPhone = _phone.text;
      _initialArea = _area.text;
      _initialEmail = _email.text;
      _initialBirth = _birthDate;
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _saving = false;
      });
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).saved);
      }
    } catch (e) {
      logError('account_details_screen._save', e);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = failureFrom(e, operation: 'save_profile').message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final birthLabel = _birthDate == null
        ? l10n.selectBirthDate
        : localeCode == 'ar'
            ? toArabicDigits(DateFormat('d MMMM y', 'ar').format(_birthDate!))
            : DateFormat('d MMMM y', 'en').format(_birthDate!);

    return AccountScaffold(
      title: l10n.accountDetails,
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.screenPadding),
          child: AppButton(
            label: l10n.saveChanges,
            loading: _saving,
            onPressed: _dirty && !_loading ? _save : null,
          ),
        ),
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpace.screenPadding),
              children: [
                AccountCard(
                  child: Column(
                    children: [
                      AppTextField(
                        controller: _name,
                        label: l10n.accountName,
                        hint: l10n.nameHint,
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _phone,
                        label: l10n.accountPhone,
                        hint: '01xxxxxxxxx',
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _area,
                        label: l10n.accountArea,
                        hint: l10n.areaHint,
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _email,
                        label: l10n.accountEmail,
                        hint: 'name@example.com',
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => _markDirty(),
                      ),
                      const SizedBox(height: AppSpace.x4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.accountBirthDate,
                            style: AppText.of(
                              context,
                            ).body.copyWith(color: AppColors.body),
                          ),
                          const SizedBox(height: AppSpace.x1),
                          InkWell(
                            onTap: _pickBirthDate,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.x3,
                                vertical: AppSpace.x3,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.hairline),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.control,
                                ),
                              ),
                              child: Text(
                                birthLabel,
                                style: AppText.of(context).body
                                    .copyWith(color: AppColors.body)
                                    .copyWith(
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
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          _error!,
                          style: AppText.of(
                            context,
                          ).caption.copyWith(color: AppColors.clay700),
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
