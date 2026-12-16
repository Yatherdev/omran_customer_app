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
import '../../../core/error_log.dart';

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
              child: const Text('جرّب تاني'),
            ),
          ),
          data: (p) {
            if (p == null) {
              return const Center(child: Text('مفيش حساب'));
            }
            final name = (p['full_name'] as String?)?.trim() ?? '';
            final phone = (p['phone'] as String?) ?? '';
            final email = (p['email'] as String?) ?? '';
            final initial = name.isEmpty ? '؟' : name.characters.first;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                // Membership-style profile card.
                _ProfileCard(
                  name: name.isEmpty ? 'حسابي' : name,
                  phone: phone,
                  email: email,
                  initial: initial,
                  onTap: () => context.push('/account/details'),
                ),
                const SizedBox(height: AppSpacing.x5),

                const AccountSectionLabel('بياناتي', icon: Icons.badge_outlined),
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

                const AccountSectionLabel('محتواي', icon: Icons.auto_awesome_outlined),
                AccountGroup(rows: [
                  AccountRow(
                    icon: Icons.notifications_none,
                    label: 'الإشعارات',
                    onTap: () => context.push('/notifications'),
                  ),
                  AccountRow(
                    icon: Icons.verified_outlined,
                    label: 'ضماناتي',
                    onTap: () => context.push('/account/warranties'),
                  ),
                ]),
                const SizedBox(height: AppSpacing.x4),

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
                const SizedBox(height: AppSpacing.x4),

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
    } catch (e) {
      logError('account_hub_screen._contact', e);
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
                        'ده هيمسح حسابك وبياناتك نهائي، مفيش رجوع بعد التأكيد.',
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
              ),
              if (serverReason != null) ...[
                const SizedBox(height: AppSpacing.x3),
                Text(
                  serverReason!,
                  style: AppText.caption.copyWith(color: AppColors.clay700),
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
                } catch (e) {
                  logError('account_hub_screen._confirmDelete', e);
                  setDlg(() => serverReason = 'حصلت مشكلة، جرّب تاني');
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
    if (phone.isEmpty) return const SizedBox.shrink();
    return AccountRow(
      icon: Icons.call_outlined,
      label: 'اتصل بينا — الرقم التاني',
      onTap: () => _launchPhone(context, phone, whatsapp: false),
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

  /// Membership card: warm wood gradient, faint growth rings, avatar with a
/// gold ring, name + contact lines, «من عمران» endorsement. Taps through to
/// بياناتي.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.phone,
    required this.email,
    required this.initial,
    required this.onTap,
  });

  final String name;
  final String phone;
  final String email;
  final String initial;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.heroGradientStart, AppColors.heroGradientEnd],
            ),
          ),
          child: Stack(
            children: [
              // Faint growth-ring motif, echoing the wordmark dot.
              const PositionedDirectional(
                top: -60,
                end: -40,
                child: _Rings(),
              ),
              const PositionedDirectional(
                bottom: -70,
                start: -50,
                child: _Rings(),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.x5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.white.withValues(alpha: 0.14),
                            border: Border.all(
                              color: AppColors.accentGold,
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              initial,
                              style: AppText.title.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.edit_outlined,
                          color: AppColors.oak200,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x4),
                    Text(
                      name,
                      style: AppText.title.copyWith(color: AppColors.white),
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    if (phone.isNotEmpty)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          phone,
                          textAlign: TextAlign.right,
                          style: AppText.bodyMedium.copyWith(
                            color: AppColors.oak200,
                          ),
                        ),
                      ),
                    if (email.isNotEmpty)
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          email,
                          textAlign: TextAlign.right,
                          style: AppText.caption.copyWith(
                            color: AppColors.oak200,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.x4),
                    Container(
                      height: 1,
                      color: AppColors.white.withValues(alpha: 0.25),
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Row(
                      children: [
                        Text(
                          'OMRAN',
                          style: AppText.tiny.copyWith(
                            color: AppColors.accentGold,
                            letterSpacing: 2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'من عمران للأثاث والتصنيع',
                          style: AppText.tiny.copyWith(
                            color: AppColors.oak200,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Concentric circles for the card backdrop (very low opacity).
class _Rings extends StatelessWidget {
  const _Rings();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(220, 220),
      painter: _RingsPainter(),
    );
  }
}

class _RingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.white.withValues(alpha: 0.10);
    final center = Offset(size.width / 2, size.height / 2);
    for (var r = 30.0; r < size.width / 2; r += 26) {
      canvas.drawCircle(center, r, paint);
    }
    // Gold dot at the centre, echoing the wordmark.
    canvas.drawCircle(
      center,
      5,
      Paint()..color = AppColors.accentGold.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
