import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../brand/wordmark.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/bottom_nav.dart';
import '../../widgets/common.dart';
import '../requests/requests_screen.dart'
    show myRequestsProvider, requestStatusLabel;

/// Signed-in shell with the customer bottom bar (spec 05, navigation note).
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

final _homeCategoriesProvider = FutureProvider(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'صباح الخير';
  if (h < 18) return 'مساء الخير';
  return 'مساء النور';
}

/// C3 Home [p15]: greeting, current request card with status + next step,
/// «اطلب بالقسم» shortcuts, and the big «اعرف التكلفة» brand card.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?) ?? '';
    final requests = ref.watch(myRequestsProvider).valueOrNull ?? const [];
    final categories = ref.watch(_homeCategoriesProvider).valueOrNull ??
        const <Category>[];

    // Incomplete profile (e.g. landed here via email-confirm deep link)
    // goes through the same name+area step as OTP sign-up.
    if (profileAsync.hasValue && name.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/profile');
      });
    }

    // First live request = current work; drafts excluded.
    Map<String, dynamic>? current;
    for (final r in requests) {
      final status = r['status'] as String? ?? 'draft';
      final draft = r['draft'] as bool? ?? true;
      if (!draft && status != 'draft' &&
          !const {'delivered', 'closed', 'cancelled'}.contains(status)) {
        current = r;
        break;
      }
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(), style: AppText.caption),
                    Text(
                      name.isEmpty ? 'أهلاً بيك' : name,
                      style: AppText.title,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),

          // Current request card (only when a live request exists).
          if (current != null) ...[
            _CurrentRequestCard(request: current),
            const SizedBox(height: AppSpacing.x4),
          ],

          // Big brand card: know the cost.
          AppCard(
            padding: EdgeInsets.zero,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF9A6A40), Color(0xFFCFA46B)],
                ),
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
              ),
              padding: const EdgeInsets.all(AppSpacing.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Wordmark(
                    fontSize: 30,
                    color: Color(0xFFFFF8EC),
                    ringColor: Color(0xFFF6D9A0),
                    centerColor: Color(0xFFF6D9A0),
                    backgroundColor: Color(0xFFB98547),
                    showEndorsement: false,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'اعرف التكلفة',
                    style: AppText.brandDisplay.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'اختار اللي تحبه وارفع صورته. الخبير يرجعلك بسعر مفصل',
                    style: AppText.body.copyWith(color: AppColors.oak200),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  FilledButton(
                    onPressed: () => context.push('/categories'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentGold,
                      foregroundColor: const Color(0xFF3B2616),
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppRadius.button),
                      ),
                    ),
                    child: const Text('ابدأ طلب جديد'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x5),

          // Category shortcuts (اطلب بالقسم).
          if (categories.isNotEmpty) ...[
            Text('اطلب بالقسم', style: AppText.section),
            const SizedBox(height: AppSpacing.x3),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.x2),
                itemBuilder: (_, i) {
                  final c = categories[i];
                  return ActionChip(
                    label: Text(c.nameAr),
                    onPressed: () => context.push('/categories'),
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: AppText.bodyMedium,
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
          ],

          Text(
            'من وود للأثاث والتصنيع',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.x2),
        ],
      ),
    );
  }
}

/// Live request summary on home: category, status chip, next step.
class _CurrentRequestCard extends StatelessWidget {
  const _CurrentRequestCard({required this.request});

  final Map<String, dynamic> request;

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلبك';
    final status = request['status'] as String? ?? '';
    return AppCard(
      onTap: () => context.push('/request/${request['id']}'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.oak100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: AppColors.textBrown,
            ),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('طلبك الحالي', style: AppText.caption),
                Text(category, style: AppText.section),
                Text(
                  requestStatusLabel(status),
                  style: AppText.caption.copyWith(color: AppColors.sage700),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_left, color: AppColors.oak500),
        ],
      ),
    );
  }
}
