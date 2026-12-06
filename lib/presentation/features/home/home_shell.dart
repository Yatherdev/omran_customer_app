import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/bottom_nav.dart';
import '../../widgets/buttons.dart';

/// Signed-in shell with the customer bottom bar (spec 05, navigation note).
/// C3 home content is filled in during the catalog milestone; tabs that are
/// not built yet show a clear placeholder.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    AppNavItem(label: 'الرئيسية', icon: Icons.home_outlined),
    AppNavItem(label: 'طلباتي', icon: Icons.assignment_outlined),
    AppNavItem(label: 'المحادثات', icon: Icons.chat_bubble_outline),
    AppNavItem(label: 'حسابي', icon: Icons.person_outline),
  ];

  void _onTap(BuildContext context, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => _onTap(context, i),
        items: _tabs,
      ),
    );
  }
}

/// C3 Home [p13-15]: big «اعرف التكلفة» card, current request slot,
/// category shortcuts. Category shortcuts need the catalog repository;
/// wired in the next milestone.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?) ?? '';

    // Incomplete profile (e.g. landed here via email-confirm deep link)
    // goes through the same name+area step as OTP sign-up.
    if (profileAsync.hasValue && name.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/profile');
      });
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isEmpty ? 'أهلاً بيك' : 'أهلاً $name',
                  style: AppText.title,
                ),
              ),
              IconButton(
                tooltip: 'تسجيل الخروج',
                icon: const Icon(Icons.logout, color: AppColors.textBrown),
                onPressed: () =>
                    ref.read(authRepositoryProvider).signOut(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          // Current request card appears here once requests exist.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('اعرف التكلفة', style: AppText.brandDisplay),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'صوّر اللي عاجبك، والخبير يحسبهالك بند بند',
                    style: AppText.body.copyWith(color: AppColors.textBrown),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  AppButton(
                    label: 'ابدأ طلب',
                    style: AppButtonStyle.bright,
                    onPressed: () => context.push('/categories'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


