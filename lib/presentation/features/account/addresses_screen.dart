import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/account_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/feedback.dart';
import '../../widgets/inputs.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';

/// عناوين العميل [spec 12]: قائمة، إضافة، تعديل، وحذف عنوان محفوظ.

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
          if (snap.hasError) {
            return AppErrorState(
              title: 'مش قادرين نحمّل العناوين',
              onRetry: _reload,
            );
          }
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
                  label: Text(items.length >= 5
                      ? 'وصلت للحد الأقصى ٥ عناوين'
                      : 'ضيف عنوان'),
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
    } catch (e) {
      logError('addresses_screen._save', e);
      setState(() {
        _saving = false;
        _error = 'حصلت مشكلة، جرّب تاني';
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
            label: 'احفظ العنوان',
            isLoading: _saving,
            onPressed: _save,
          ),
          ],
        ),
      ),
    );
  }
}

