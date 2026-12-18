import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/account_repository.dart';
import '../../../data/auth_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/auth_strings.dart';
import '../../../core/formatters.dart';
import '../../../core/kit/app_icons.dart';
import '../../../widgets/app_bell_button.dart';
import 'account_scaffold.dart';
import 'membership_card.dart';
import '../../../core/error_log.dart';
import '../../../core/workshop_info.dart';
import '../../../core/theme/theme.dart';

/// حسابي hub: profile header + five groups + logout/delete.
class AccountHubScreen extends ConsumerWidget {
  const AccountHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(profileProvider),
              child: const Text('جرّب تاني'),
            ),
          ),
          data: (p) {
            if (p == null) {
              return const Center(child: Text('مفيش حساب'));
            }
            final name = (p['full_name'] as String?)?.trim() ?? '';
            final phone = (p['phone'] as String?) ?? '';
            final language = (p['language'] as String?) == 'en' ? 'English' : 'عربي';

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screenPadding,
                AppSpace.x2,
                AppSpace.screenPadding,
                AppSpace.x6,
              ),
              children: [
                // الهيدر: الجرس على الشمال، والعنوان على اليمين.
                Row(
                  children: [
                    const AppBellButton(),
                    const SizedBox(width: AppSpace.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('حسابي', style: AppText.of(context).title),
                          const SizedBox(height: 2),
                          Text(
                            'عضوية عمران',
                            style: AppText.of(context).caption.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.x4),

                // كارت العضوية الفخم: كارت بنك كريمي، واللوجو بطل الكارت.
                MembershipCard(
                  name: name.isEmpty ? 'حسابي' : name,
                  phone: phone,
                  onTap: () => context.push('/account/details'),
                ),
                const SizedBox(height: AppSpace.x5),

                const AccountSectionLabel('بياناتي', icon: Icons.badge_outlined),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.person_outline,
                    label: 'بياناتي',
                    onTap: () => context.push('/account/details'),
                  ),
                  const _AddressCountRow(),
                  AccountRow(
                    icon: Icons.language_outlined,
                    label: 'اللغة',
                    value: language,
                    onTap: () => context.push('/account/language'),
                  ),
                  AccountRow(
                    icon: Icons.lock_outline,
                    label: AuthStrings.passwordLabel,
                    onTap: () => context.push('/account/password'),
                  ),
                ]),
                const SizedBox(height: AppSpace.x4),

                const AccountSectionLabel('محتواي', icon: Icons.auto_awesome_outlined),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.account_balance_wallet_outlined,
                    iconPaths: OmranIcons.money,
                    label: 'حسابي المالي',
                    onTap: () => context.push('/account/finance'),
                  ),
                  const _WarrantyRow(),
                ]),
                const SizedBox(height: AppSpace.x4),

                const AccountSectionLabel('الدعم', icon: Icons.support_agent_outlined),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.chat_outlined,
                    label: 'واتساب',
                    onTap: () => _contact(context, ref, whatsapp: true),
                  ),
                  AccountRow(
                    icon: Icons.call_outlined,
                    label: 'اتصل بينا',
                    onTap: () => _contact(context, ref, whatsapp: false),
                  ),
                  const _Phone2Row(),
                  AccountRow(
                    icon: Icons.report_gmailerrorred_outlined,
                    label: 'شكوى',
                    onTap: () => context.push('/account/complaint'),
                  ),
                ]),
                const SizedBox(height: AppSpace.x4),

                const AccountSectionLabel('عن التطبيق', icon: Icons.info_outline),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.info_outline,
                    label: 'عن عمران',
                    onTap: () => context.push('/account/about'),
                  ),
                  AccountRow(
                    icon: Icons.assignment_return_outlined,
                    label: 'سياسة الاستبدال',
                    onTap: () => context.push('/account/legal/replacement'),
                  ),
                  AccountRow(
                    icon: Icons.description_outlined,
                    label: 'الشروط والأحكام',
                    onTap: () => context.push('/account/legal/terms'),
                  ),
                ]),
                const SizedBox(height: AppSpace.x5),

                // Red rows: logout + delete.
                AccountCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      AccountRow(
                        icon: Icons.logout,
                        label: 'تسجيل الخروج',
                        destructive: true,
                        onTap: () => _confirmLogout(context, ref),
                      ),
                      const Divider(height: 1, color: kAccountHairline),
                      AccountRow(
                        icon: Icons.delete_outline,
                        label: 'حذف الحساب',
                        destructive: true,
                        onTap: () => _confirmDelete(context, ref),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.x6),
              ],
            );
          },
        ),
      ),
    );
  }


/// واتساب / اتصل بينا: open directly, no route. Number comes from
  /// app_config.workshop_phone at runtime.
  Future<void> _contact(
    BuildContext context,
    WidgetRef ref, {
    required bool whatsapp,
  }) async {
    String? phone;
    try {
      phone = await ref.read(accountRepositoryProvider).fetchWorkshopPhone();
    } catch (e) {
      logError('account_hub_screen._contact', e);
      phone = null;
    }
    if (phone == null || phone.isEmpty) {
      phone = WorkshopInfo.phone1Dial;
    }
    if (!context.mounted) return;
    await _launchPhone(context, phone, whatsapp: whatsapp);
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text(
          'هتخرج من حسابك على الجهاز ده. بياناتك وطلباتك هتفضل محفوظة، وتقدر ترجع تسجل دخول في أي وقت.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.clay700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    String? serverReason;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('حذف الحساب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('لو أكدت، الحساب هيتقفل ومش هتقدر تسجل دخول تاني بنفس الرقم.'),
              const SizedBox(height: AppSpace.x3),
              Container(
                padding: const EdgeInsets.all(AppSpace.x3),
                decoration: BoxDecoration(
                  color: AppColors.clay100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber, color: AppColors.clay700),
                    SizedBox(width: AppSpace.x2),
                    Expanded(
                      child: Text(
                        'ده هيمسح حسابك وبياناتك نهائي، مفيش رجوع بعد التأكيد.',
                        style: AppText.of(context).caption,
                      ),
                    ),
                  ],
                ),
              ),
              if (serverReason != null) ...[
                const SizedBox(height: AppSpace.x3),
                Text(
                  serverReason!,
                  style: AppText.of(context).caption.copyWith(color: AppColors.clay700),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.clay700),
              onPressed: () async {
                try {
                  await ref.read(accountRepositoryProvider).deleteAccount();
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } on PostgrestException catch (e) {
                  if (ctx.mounted) setDlg(() => serverReason = e.message);
                } catch (e) {
                  logError('account_hub_screen._confirmDelete', e);
                  if (ctx.mounted) {
                    setDlg(() => serverReason = 'حصلت مشكلة، جرّب تاني');
                  }
                }
              },
              child: const Text('حذف الحساب'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }
}

/// الرقم التاني للورشة — الصف بيختفي لو القيمة فاضية.
final _workshopPhone2Provider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(accountRepositoryProvider).fetchWorkshopPhone2();
  } catch (e) {
    logError('account_hub_screen._workshopPhone2Provider', e);
    return '';
  }
});

class _Phone2Row extends ConsumerWidget {
  const _Phone2Row();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(_workshopPhone2Provider).valueOrNull ?? '';
    final dial = phone.isEmpty ? WorkshopInfo.phone2Dial : phone;
    return AccountRow(
      icon: Icons.call_outlined,
      label: 'اتصل بينا — الرقم التاني',
      onTap: () => _launchPhone(context, dial, whatsapp: false),
    );
  }
}

Future<void> _launchPhone(
  BuildContext context,
  String phone, {
  required bool whatsapp,
}) async {
  final digits = phone.replaceAll(RegExp('[^0-9]'), '');
  final Uri uri;
  if (whatsapp) {
    final msg = Uri.encodeComponent('عايز أستفسر عن طلب');
    uri = Uri.parse('https://wa.me/$digits?text=$msg');
  } else {
    uri = Uri.parse('tel:$digits');
  }
  if (!context.mounted) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}


/// «العناوين» بعدد العناوين الحقيقي — الرقم بيتحدّث مع أي إضافة أو حذف.
final _addressCountProvider = FutureProvider<int>((ref) async {
  ref.watch(realtimeDbTickProvider);
  try {
    final list = await ref.watch(accountRepositoryProvider).fetchAddresses();
    return list.length;
  } catch (e) {
    logError('account_hub_screen._addressCountProvider', e);
    return 0;
  }
});

/// هل عند العميل ضمان ساري؟ اللي بيحدد كلمة «سارية» جنب ضماناتي.
final _hasActiveWarrantyProvider = FutureProvider<bool>((ref) async {
  ref.watch(realtimeDbTickProvider);
  try {
    final list = await ref.watch(accountRepositoryProvider).fetchWarranties();
    return list.any((w) => w.isActive);
  } catch (e) {
    logError('account_hub_screen._hasActiveWarrantyProvider', e);
    return false;
  }
});

class _AddressCountRow extends ConsumerWidget {
  const _AddressCountRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_addressCountProvider).valueOrNull ?? 0;
    return AccountRow(
      icon: Icons.location_on_outlined,
      label: 'العناوين',
      value: count == 0 ? null : _addressPhrase(count),
      onTap: () => context.push('/account/addresses'),
    );
  }
}

String _addressPhrase(int n) {
  if (n == 1) return 'عنوان واحد';
  if (n == 2) return 'عنوانين';
  return '${formatCountAr(n)} عناوين';
}

class _WarrantyRow extends ConsumerWidget {
  const _WarrantyRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(_hasActiveWarrantyProvider).valueOrNull ?? false;
    return AccountRow(
      icon: Icons.verified_outlined,
      label: 'ضماناتي',
      value: active ? 'سارية' : null,
      onTap: () => context.push('/account/warranties'),
    );
  }
}
