import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/app_image.dart';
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

/// Categories with signed catalog-media URLs (same signing as C4).
final _homeCategoriesProvider = FutureProvider(
  (ref) async {
    final repo = ref.watch(catalogRepositoryProvider);
    final items = await repo.fetchCategories();
    final urls = <String, String?>{};
    for (final c in items) {
      final path = c.imagePath;
      if (path == null || path.isEmpty) continue;
      urls[c.id] = path.startsWith('http')
          ? path
          : await repo.signedUrl('catalog-media', path);
    }
    return (items: items, urls: urls);
  },
);

/// Short tagline per category shown under the image card.
const _categoryHints = <String, String>{
  'مطابخ': 'مطبخك على ذوقك',
  'غرف نوم': 'نوم هادي بتصميمك',
  'أطفال': 'غرفة تنمو معاه',
  'دواليب': 'تخزين مرتب وأنيق',
  'سفرة': 'سفرة تجمع الكل',
  'أنتريهات وركنات': 'ركن يستقبلك',
  'تلفزيون': 'تلفزيونك بمكانه',
  'تخزين': 'كل حاجة ليها مكان',
  'مكتبي': 'شغل بارتياح',
  'تصميم خاص': 'فكرتك، بصماتك',
};

/// Bundled category artwork (assets/sections) keyed by category name_ar.
/// Used until catalog-media images are uploaded to the bucket.
const _categoryAssets = <String, String>{
  'مطابخ': 'assets/sections/kitchen.png',
  'غرف نوم': 'assets/sections/bedroom.png',
  'أطفال': 'assets/sections/closet.png',
  'دواليب': 'assets/sections/wardrobe.png',
  'سفرة': 'assets/sections/dining.png',
  'أنتريهات وركنات': 'assets/sections/sofa.png',
  'تلفزيون': 'assets/sections/tv-unit.png',
  'تخزين': 'assets/sections/fridge.png',
  'مكتبي': 'assets/sections/office.png',
  'تصميم خاص': 'assets/sections/special_design.png',
};

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'صباح الخير';
  if (h < 18) return 'مساء الخير';
  return 'مساء النور';
}

/// C3 Home [p15]: greeting, «اعرف التكلفة» brand card, live request card
/// with a 3-step progress line, and «اطلب بالقسم» grid.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _showAllCategories = false;
  static const _collapsedCount = 4;

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final name = (profile?['full_name'] as String?) ?? '';
    final requests = ref.watch(myRequestsProvider).valueOrNull ?? const [];
    final categoriesAsync = ref.watch(_homeCategoriesProvider);
    final categories = categoriesAsync.valueOrNull?.items ??
        const <Category>[];
    final imageUrls = categoriesAsync.valueOrNull?.urls ??
        const <String, String?>{};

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

    final visible = _showAllCategories
        ? categories
        : categories.take(_collapsedCount).toList();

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

          // Big brand card first: know the cost.
          _PriceCard(onStart: () => context.push('/categories')),
          const SizedBox(height: AppSpacing.x4),

          // Live request card with 3-step progress.
          if (current != null) ...[
            _CurrentRequestCard(request: current),
            const SizedBox(height: AppSpacing.x5),
          ],

          // Category shortcuts (اطلب بالقسم) - 2-column grid.
          if (categories.isNotEmpty) ...[
            Row(
              children: [
                Text('اطلب بالقسم', style: AppText.section),
                const Spacer(),
                if (categories.length > _collapsedCount)
                  TextButton(
                    onPressed: () => setState(
                      () => _showAllCategories = !_showAllCategories,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textBrown,
                      minimumSize: const Size(0, 40),
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
                    ),
                    child: Text(
                      _showAllCategories ? 'عرض أقل' : 'المزيد',
                      style: AppText.bodyMedium,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.x3),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.x2,
                crossAxisSpacing: AppSpacing.x3,
                childAspectRatio: 1.0,
              ),
              itemCount: visible.length,
              itemBuilder: (_, i) {
                final c = visible[i];
                return _CategoryTile(
                  category: c,
                  assetPath: _categoryAssets[c.nameAr],
                  imageUrl: imageUrls[c.id],
                  onTap: () => context.push('/categories'),
                );
              },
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

/// Gradient «اعرف التكلفة» brand card (no wordmark text on home).
class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF8A5A33), Color(0xFFD9B077)],
          ),
          borderRadius:
              BorderRadius.circular(AppRadius.card),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A5A33).withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.x5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Decorative concentric rings (brand motif).
            Align(
              alignment: AlignmentDirectional.topEnd,
              child: Container(
                width: 64,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFFF3DC).withValues(alpha: 0.55),
                    width: 10,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFFF3DC),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'اعرف التكلفة',
              style: AppText.brandDisplay.copyWith(
                color: AppColors.white,
                fontSize: 28,
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'اختار اللي تحبه وارفع صورته. الخبير يرجعلك بسعر مفصل',
              style: AppText.body.copyWith(color: AppColors.oak200),
            ),
            const SizedBox(height: AppSpacing.x4),
            FilledButton(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentGold,
                foregroundColor: const Color(0xFF3B2616),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
              ),
              child: const Text('ابدأ طلب جديد'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live request summary on home: category, status chip, and a 3-step
/// progress line (الطلب / العرض والتعاقد / التنفيذ والتسليم).
class _CurrentRequestCard extends StatelessWidget {
  const _CurrentRequestCard({required this.request});

  final Map<String, dynamic> request;

  /// Milestone index reached for [status]:
  /// 0 = request received, 1 = quote/contract stage, 2 = production+delivery.
  static int _stageOf(String status) {
    if (const {'in_production', 'ready_for_delivery', 'delivered', 'closed'}
        .contains(status)) {
      return 2;
    }
    if (const {
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'contracted',
    }.contains(status)) {
      return 1;
    }
    return 0;
  }

  static const _steps = ['طلبك', 'العرض والتعاقد', 'التنفيذ والتسليم'];

  @override
  Widget build(BuildContext context) {
    final category =
        (request['categories'] as Map?)?['name_ar'] as String? ?? 'طلبك';
    final status = request['status'] as String? ?? '';
    final stage = _stageOf(status);

    return AppCard(
      onTap: () => context.push('/request/${request['id']}'),
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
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
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  requestStatusLabel(status),
                  style: AppText.caption.copyWith(
                    color: AppColors.sage700,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          _StepProgress(steps: _steps, currentStage: stage),
        ],
      ),
    );
  }
}

/// Horizontal 3-step progress line: filled line up to [currentStage],
/// nodes for each step, labels underneath.
class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.steps, required this.currentStage});

  final List<String> steps;
  final int currentStage;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: i <= currentStage
                      ? AppColors.sage600
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < currentStage
                      ? AppColors.sage600
                      : i == currentStage
                          ? AppColors.accentGold
                          : AppColors.oak100,
                  border: Border.all(
                    color: i <= currentStage
                        ? AppColors.sage600
                        : AppColors.border,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: i < currentStage
                      ? const Icon(Icons.check,
                          size: 15, color: AppColors.white)
                      : Text(
                          '${i + 1}',
                          style: AppText.caption.copyWith(
                            color: i == currentStage
                                ? const Color(0xFF3B2616)
                                : AppColors.oak500,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 74,
                child: Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: i <= currentStage
                        ? AppColors.textBrown
                        : AppColors.oak500,
                    fontWeight:
                        i == currentStage ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Rectangular category tile for the home grid: image fills the card,
/// name sits on a bottom scrim. Falls back to a wood gradient.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.assetPath,
    required this.imageUrl,
    required this.onTap,
  });

  final Category category;
  final String? assetPath;
  final String? imageUrl;
  final VoidCallback onTap;

  Widget _gradientFallback() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFB98547), Color(0xFF8A5A33)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.weekend_outlined,
          color: Color(0xFFFFF3DC),
          size: 34,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = _categoryHints[category.nameAr];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1E3A5F), Color(0xFF0E2038)],
            ),
            border: Border.all(
              color: const Color(0xFFFFF3DC).withValues(alpha: 0.18),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E2038).withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top: image edge-to-edge with a soft fade into navy.
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      assetPath != null
                          ? Image.asset(
                              assetPath!,
                              fit: BoxFit.cover,
                              cacheWidth: 400,
                              errorBuilder: (_, __, ___) =>
                                  _gradientFallback(),
                            )
                          : imageUrl != null && imageUrl!.isNotEmpty
                              ? AppImage(
                                  url: imageUrl!, memCacheWidth: 400)
                              : _gradientFallback(),
                      Positioned(
                        right: 0,
                        left: 0,
                        bottom: 0,
                        height: 28,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF0E2038)
                                    .withValues(alpha: 0),
                                const Color(0xFF0E2038)
                                    .withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom panel: the navy card gradient shows through;
                // Kufi name in white, gold rule, soft-blue hint.
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x3,
                    AppSpacing.x2,
                    AppSpacing.x3,
                    AppSpacing.x3,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.accentGold.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        category.nameAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppText.kufi,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                          color: Color(0xFFFDF6EA),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 22,
                        height: 2,
                        decoration: BoxDecoration(
                          color: AppColors.accentGold,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                            color: Color(0xFFB9CFE4),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
