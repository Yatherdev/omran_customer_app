import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/account_repository.dart';
import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'account_scaffold.dart';

/// حسابي hub [spec 12b]: profile header + five groups + logout/delete.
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
              child: const Text('حاول تاني'),
            ),
          ),
          data: (p) {
            if (p == null) {
              return const Center(child: Text('مفيش حساب'));
            }
            final name = (p['full_name'] as String?)?.trim() ?? '';
            final phone = (p['phone'] as String?) ?? '';
            final initial = name.isEmpty ? '؟' : name.characters.first;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                // Header card.
                Material(
                  color: AppColors.textBrown,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push('/account/details'),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.x4),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.accentGold,
                            child: Text(
                              initial,
                              style: AppText.title.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.isEmpty ? 'حسابي' : name,
                                  style: AppText.section.copyWith(
                                    color: AppColors.white,
                                  ),
                                ),
                                if (phone.isNotEmpty)
                                  Text(
                                    phone,
                                    style: AppText.caption.copyWith(
                                      color: AppColors.oak200,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_left,
                            color: AppColors.oak200,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x5),

                const AccountSectionLabel('بياناتي'),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.person_outline,
                    label: 'بياناتي',
                    onTap: () => context.push('/account/details'),
                  ),
                  AccountRow(
                    icon: Icons.location_on_outlined,
                    label: 'العناوين',
                    onTap: () => context.push('/account/addresses'),
                  ),
                  AccountRow(
                    icon: Icons.language_outlined,
                    label: 'اللغة',
                    onTap: () => context.push('/account/language'),
                  ),
                ]),
                const SizedBox(height: AppSpacing.x4),

                const AccountSectionLabel('محتواي'),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.favorite_border,
                    label: 'المفضلة',
                    onTap: () => context.push('/account/favorites'),
                  ),
                  AccountRow(
                    icon: Icons.verified_outlined,
                    label: 'ضماناتي',
                    onTap: () => context.push('/account/warranties'),
                  ),
                ]),
                const SizedBox(height: AppSpacing.x4),

                const AccountSectionLabel('التفضيلات'),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.notifications_outlined,
                    label: 'الإشعارات',
                    onTap: () => context.push('/account/notifications'),
                  ),
                ]),
                const SizedBox(height: AppSpacing.x4),

                const AccountSectionLabel('الدعم'),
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
                  AccountRow(
                    icon: Icons.report_gmailerrorred_outlined,
                    label: 'شكوى',
                    onTap: () => context.push('/account/complaint'),
                  ),
                ]),
                const SizedBox(height: AppSpacing.x4),

                const AccountSectionLabel('عن التطبيق'),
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
                const SizedBox(height: AppSpacing.x5),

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
                const SizedBox(height: AppSpacing.x6),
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
    } catch (_) {
      phone = null;
    }
    if (phone == null || phone.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('رقم الورشة مش متاح')),
        );
      }
      return;
    }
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
              const SizedBox(height: AppSpacing.x3),
              Container(
                padding: const EdgeInsets.all(AppSpacing.x3),
                decoration: BoxDecoration(
                  color: AppColors.clay100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber, color: AppColors.clay700),
                    SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Text(
                        'ده هيمسح حسابك وبياناتك ومفضلتك نهائي، مفيش رجوع بعد التأكيد.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              if (serverReason != null) ...[
                const SizedBox(height: AppSpacing.x3),
                Text(
                  serverReason!,
                  style: const TextStyle(
                    color: AppColors.clay700,
                    fontSize: 13,
                  ),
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
                  setDlg(() => serverReason = e.message);
                } catch (_) {
                  setDlg(() => serverReason = 'حصلت مشكلة، حاول تاني');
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
