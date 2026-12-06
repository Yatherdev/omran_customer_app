import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/account_repository.dart';
import '../../../data/auth_repository.dart';
import '../../../presentation/app.dart' show localeProvider;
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

/// العناوين [spec 12d]: max 5 saved addresses, one default.
class AddressesScreen extends ConsumerStatefulWidget {
  const AddressesScreen({super.key});

  @override
  ConsumerState<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends ConsumerState<AddressesScreen> {
  late Future<List<CustomerAddress>> _future =
      ref.read(accountRepositoryProvider).fetchAddresses();

  void _reload() => setState(() {
        _future = ref.read(accountRepositoryProvider).fetchAddresses();
      });

  Future<void> _editSheet([CustomerAddress? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddressSheet(existing: existing),
    );
    if (saved == true) _reload();
  }

  Future<void> _delete(CustomerAddress a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحذف العنوان؟'),
        content: const Text('العنوان هيتشال من حسابك.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.clay700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(accountRepositoryProvider).deleteAddress(a.id);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: 'العناوين',
      child: FutureBuilder<List<CustomerAddress>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              if (items.isEmpty)
                const AccountEmptyState(
                  icon: Icons.location_off_outlined,
                  title: 'مفيش عناوين محفوظة',
                  message: 'ضيف عنوان عشان نعرف نوصلك.',
                  actionLabel: 'ضيف عنوان',
                  footer: 'تقدر تحفظ لحد ٥ عناوين، وتختار واحد منهم هو الافتراضي.',
                )
              else ...[
                for (final a in items) ...[
                  AccountCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _LabelChip(label: a.label),
                            if (a.isDefault) ...[
                              const SizedBox(width: AppSpacing.x2),
                              _LabelChip(
                                label: 'الافتراضي',
                                filled: true,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Text(a.city, style: AppText.section),
                        const SizedBox(height: AppSpacing.x1),
                        Text(
                          a.street,
                          style: AppText.body.copyWith(
                            color: AppColors.textBrown,
                          ),
                        ),
                        if (a.landmark != null &&
                            a.landmark!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.x1),
                          Text(a.landmark!, style: AppText.caption),
                        ],
                        const SizedBox(height: AppSpacing.x3),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () => _editSheet(a),
                              child: const Text('تعديل'),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            OutlinedButton(
                              onPressed: () => _delete(a),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.clay700,
                              ),
                              child: const Text('حذف'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                ],
              ],
              if (items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.x2,
                  ),
                  child: Text(
                    'تقدر تحفظ لحد ٥ عناوين، وتختار واحد منهم هو الافتراضي.',
                    style: AppText.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: AppSpacing.x2),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: items.length >= 5
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('وصلت للحد الأقصى ٥ عناوين'),
                            ),
                          );
                        }
                      : () => _editSheet(),
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة عنوان'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textBrown,
                    side: const BorderSide(color: AppColors.oak400),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.x3,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip({required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: filled ? AppColors.textBrown : AppColors.oak100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: filled ? AppColors.white : AppColors.textBrown,
        ),
      ),
    );
  }
}

class _AddressSheet extends ConsumerStatefulWidget {
  const _AddressSheet({this.existing});

  final CustomerAddress? existing;

  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  final _label = TextEditingController();
  final _city = TextEditingController();
  final _street = TextEditingController();
  final _landmark = TextEditingController();
  String _preset = 'البيت';
  bool _isDefault = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    if (a != null) {
      _label.text = a.label;
      _city.text = a.city;
      _street.text = a.street;
      _landmark.text = a.landmark ?? '';
      _isDefault = a.isDefault;
      _preset = const {'البيت', 'الشغل'}.contains(a.label) ? a.label : 'مخصص';
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _city.dispose();
    _street.dispose();
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_city.text.trim().isEmpty || _street.text.trim().isEmpty) {
      setState(() => _error = 'مطلوب');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      var label = _preset == 'مخصص'
          ? (_label.text.trim().isEmpty ? 'عنوان' : _label.text.trim())
          : _preset;
      if (_preset == 'مخصص' && _label.text.trim().isNotEmpty) {
        label = _label.text.trim();
      }
      await ref.read(accountRepositoryProvider).saveAddress(
            widget.existing,
            label: label,
            city: _city.text.trim(),
            street: _street.text.trim(),
            landmark: _landmark.text.trim().isEmpty
                ? null
                : _landmark.text.trim(),
            isDefault: _isDefault,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      setState(() {
        _saving = false;
        _error = 'حصلت مشكلة، حاول تاني';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.screenPadding,
        right: AppSpacing.screenPadding,
        top: AppSpacing.x4,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.x4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('إضافة عنوان', style: AppText.section),
          const SizedBox(height: AppSpacing.x4),
          Wrap(
            spacing: AppSpacing.x2,
            children: [
              for (final p in const ['البيت', 'الشغل', 'مخصص'])
                ChoiceChip(
                  label: Text(p),
                  selected: _preset == p,
                  onSelected: (_) => setState(() => _preset = p),
                ),
            ],
          ),
          if (_preset == 'مخصص') ...[
            const SizedBox(height: AppSpacing.x3),
            AppTextField(
              controller: _label,
              label: 'اسم العنوان',
              hint: 'مثال: بيت الوالدة',
            ),
          ],
          const SizedBox(height: AppSpacing.x3),
          AppTextField(
            controller: _city,
            label: 'المدينة',
            hint: 'مثال: القاهرة',
          ),
          const SizedBox(height: AppSpacing.x3),
          AppTextField(
            controller: _street,
            label: 'العنوان بالتفصيل',
            hint: 'الشارع، رقم العمارة، الدور',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.x3),
          AppTextField(
            controller: _landmark,
            label: 'علامة مميزة (اختياري)',
            hint: 'مثال: جنب مسجد النور',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تعيين كافتراضي'),
            value: _isDefault,
            onChanged: (v) => setState(() => _isDefault = v),
          ),
          if (_error != null)
            Text(
              _error!,
              style: AppText.caption.copyWith(color: AppColors.clay700),
            ),
          const SizedBox(height: AppSpacing.x3),
          AppButton(
            label: 'حفظ',
            isLoading: _saving,
            onPressed: _save,
          ),
          ],
        ),
      ),
    );
  }
}

/// اللغة [spec 12e]: ar/en radio, persists on profile + locale provider.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final current = (profile?['language'] as String?) ?? 'ar';
    final locale = ref.watch(localeProvider);

    return AccountScaffold(
      title: 'اللغة',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LangRow(
                  title: 'عربي',
                  sub: 'لغة التطبيق الافتراضية',
                  selected: current == 'ar' || locale.languageCode == 'ar',
                  onTap: () => _pick(context, ref, 'ar'),
                ),
                const Divider(height: 1, color: kAccountHairline),
                _LangRow(
                  title: 'English',
                  sub: 'English (US)',
                  selected: current == 'en' || locale.languageCode == 'en',
                  onTap: () => _pick(context, ref, 'en'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          AccountCard(
            child: Text(
              'لما تغيّر اللغة التطبيق هيعيد التشغيل لوحده عشان يتطبق التغيير.',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    String lang,
  ) async {
    ref.read(localeProvider.notifier).state = Locale(lang);
    try {
      await ref.read(authRepositoryProvider).savePreferences(language: lang);
      ref.invalidate(profileProvider);
    } catch (_) {}
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodyMedium),
                  Text(sub, style: AppText.caption),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? AppColors.textBrown : AppColors.oak400,
            ),
          ],
        ),
      ),
    );
  }
}
