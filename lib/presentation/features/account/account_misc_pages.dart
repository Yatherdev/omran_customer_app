import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../data/account_repository.dart';
import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/inputs.dart';
import 'account_scaffold.dart';

/// المفضلة [spec 12f]: saved products grid + approved empty state.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(_favoritesProvider);
    return AccountScaffold(
      title: 'المفضلة',
      child: favs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('حصلت مشكلة، حاول تاني')),
        data: (items) {
          if (items.isEmpty) {
            return AccountEmptyState(
              icon: Icons.favorite_border,
              title: 'مفيش حاجة في المفضلة',
              message: 'المنتجات اللي تحبها هتظهر هنا عشان ترجع لها بسرعة.',
              actionLabel: 'اتفرج على المنتجات',
              onAction: () => context.go('/home'),
              footer: 'الأسعار بتتأكد في العرض النهائي.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.x3,
                crossAxisSpacing: AppSpacing.x3,
                childAspectRatio: 0.75,
                children: [
                  for (final f in items)
                    _FavoriteCard(item: f),
                ],
              ),
              const SizedBox(height: AppSpacing.x4),
              Text(
                'الأسعار بتتأكد في العرض النهائي.',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

final _favoritesProvider = FutureProvider(
  (ref) => ref.watch(accountRepositoryProvider).fetchFavorites(),
);

class _FavoriteCard extends ConsumerWidget {
  const _FavoriteCard({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AccountCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.oak100,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.chair_outlined,
                  size: 40,
                  color: AppColors.oak400,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.x2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.title ?? item.itemKey,
                    style: AppText.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.favorite,
                    size: 18,
                    color: AppColors.clay700,
                  ),
                  onPressed: () async {
                    await ref
                        .read(accountRepositoryProvider)
                        .removeFavorite(item.id);
                    ref.invalidate(_favoritesProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('اتشال من المفضلة')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ضماناتي [spec 12g]: warranties list + empty state.
class WarrantiesScreen extends ConsumerWidget {
  const WarrantiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warranties = ref.watch(_warrantiesProvider);
    return AccountScaffold(
      title: 'ضماناتي',
      child: warranties.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('حصلت مشكلة، حاول تاني')),
        data: (items) {
          if (items.isEmpty) {
            return AccountEmptyState(
              icon: Icons.verified_outlined,
              title: 'مفيش ضمانات مسجلة',
              message: 'لما تشتري منتج بضمان، الضمان هيتسجل هنا لوحده.',
              actionLabel: 'شوف طلباتي',
              onAction: () => context.go('/requests'),
              footer:
                  'الضمان بيمشي من تاريخ الشراء. لو خلص، تقدر تطلب صيانة مدفوعة من نفس الزرار.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              for (final w in items) ...[
                AccountCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.sage100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.verified_outlined,
                              color: AppColors.sage700,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x3),
                          Expanded(
                            child: Text(
                              w.productName,
                              style: AppText.section,
                            ),
                          ),
                          _StatusChip(active: w.isActive),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoBox(
                              label: 'تاريخ الشراء',
                              value: _fmt(w.purchasedAt),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Expanded(
                            child: _InfoBox(
                              label: 'تاريخ الانتهاء',
                              value: _fmt(w.expiresAt),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              context.push('/account/complaint?kind=صيانة'),
                          child: const Text('طلب صيانة'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              Text(
                'الضمان بيمشي من تاريخ الشراء. لو خلص، تقدر تطلب صيانة مدفوعة من نفس الزرار.',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  static String _fmt(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '-' : DateFormat('d MMM y', 'ar').format(d);
  }
}

final _warrantiesProvider = FutureProvider(
  (ref) => ref.watch(accountRepositoryProvider).fetchWarranties(),
);

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.sage100 : AppColors.clay100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'سارية' : 'منتهية',
        style: AppText.caption.copyWith(
          color: active ? AppColors.sage700 : AppColors.clay700,
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 2),
          Text(value, style: AppText.bodyMedium),
        ],
      ),
    );
  }
}

/// الإشعارات [spec 12h]: four persisted switches.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  static const _keys = [
    'order_status',
    'offers',
    'promotions',
    'workshop_messages',
  ];
  static const _defaults = {
    'order_status': true,
    'offers': true,
    'promotions': false,
    'workshop_messages': true,
  };

  Map<String, bool> _prefs = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await ref.read(profileProvider.future);
    final saved = (p?['notification_prefs'] as Map?)?.cast<String, dynamic>() ??
        const {};
    setState(() {
      _prefs = {
        for (final k in _keys)
          k: saved[k] as bool? ?? _defaults[k]!,
      };
      _loaded = true;
    });
  }

  Future<void> _set(String key, bool value) async {
    setState(() => _prefs[key] = value);
    try {
      await ref
          .read(authRepositoryProvider)
          .savePreferences(notificationPrefs: _prefs);
      ref.invalidate(profileProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('order_status', Icons.local_shipping_outlined, 'حالة الطلب',
          'كل ما حالة طلبك تتغير'),
      ('offers', Icons.local_offer_outlined, 'العروض',
          'لما ينزل عرض على حاجة بتحبها'),
      ('promotions', Icons.campaign_outlined, 'العروض الترويجية',
          'رسايل الدعاية والخصومات الموسمية'),
      ('workshop_messages', Icons.handyman_outlined, 'رسائل الورشة',
          'لو الورشة بعتتلك سؤال أو تحديث'),
    ];

    return AccountScaffold(
      title: 'الإشعارات',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: kAccountHairline),
                  _NotifRow(
                    icon: rows[i].$2,
                    title: rows[i].$3,
                    sub: rows[i].$4,
                    value: _loaded && (_prefs[rows[i].$1] ?? false),
                    onChanged: _loaded
                        ? (v) => _set(rows[i].$1, v)
                        : null,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(
            'تقدر تقفل أي نوع في أي وقت.',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _NotifRow extends StatelessWidget {
  const _NotifRow({
    required this.icon,
    required this.title,
    required this.sub,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
      ),
      secondary: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.oak100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: AppColors.textBrown),
      ),
      title: Text(title, style: AppText.bodyMedium),
      subtitle: Text(sub, style: AppText.caption),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.textBrown,
    );
  }
}

/// شكوى [spec 12i]: type dropdown + optional order + description + ≤3 photos.
class ComplaintScreen extends ConsumerStatefulWidget {
  const ComplaintScreen({super.key, this.initialKind, this.requestId});

  final String? initialKind;

  /// C23: complaint linked to an order - hides the manual order field and
  /// shows the TK- ticket number after submit.
  final String? requestId;

  static const kinds = [
    'الطلب متأخر',
    'المنتج فيه عيب',
    'المقاسات غلط',
    'مشكلة في الدفع',
    'مشكلة في التركيب',
    'صيانة',
    'حاجة تانية',
  ];

  @override
  ConsumerState<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends ConsumerState<ComplaintScreen> {
  final _picker = ImagePicker();
  final _order = TextEditingController();
  final _desc = TextEditingController();
  String? _kind;
  final List<String> _photoPaths = [];
  final List<String> _photoPreviews = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind != null &&
            ComplaintScreen.kinds.contains(widget.initialKind)
        ? widget.initialKind
        : null;
  }

  @override
  void dispose() {
    _order.dispose();
    _desc.dispose();
    super.dispose();
  }

  bool get _valid =>
      _kind != null && _desc.text.trim().length >= 10;

  Future<void> _addPhoto() async {
    if (_photoPaths.length >= 3) return;
    try {
      final f = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      final path = await ref
          .read(accountRepositoryProvider)
          .uploadComplaintPhoto(bytes);
      setState(() {
        _photoPaths.add(path);
        _photoPreviews.add(f.path);
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة في رفع الصورة')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_valid || _sending) return;
    setState(() => _sending = true);
    try {
      final ticket = await ref.read(accountRepositoryProvider).submitComplaint(
            kind: _kind!,
            orderNumber: widget.requestId == null &&
                    _order.text.trim().isNotEmpty
                ? _order.text.trim()
                : null,
            requestId: widget.requestId,
            description: _desc.text.trim(),
            photoPaths: _photoPaths,
          );
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تم إرسال شكوتك'),
          content: Text(
            ticket == null
                ? 'هنرجعلك في أقرب وقت.'
                : 'رقم بلاغك $ticket - هيرد عليك موظف خلال ساعات العمل.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تمام'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: 'شكوى',
      bottom: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppButton(
            label: 'إرسال',
            isLoading: _sending,
            onPressed: _valid ? _submit : null,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('نوع المشكلة', style: AppText.bodyMedium),
                const SizedBox(height: AppSpacing.x2),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: const InputDecoration(
                    hintText: 'اختار نوع المشكلة',
                  ),
                  items: [
                    for (final k in ComplaintScreen.kinds)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (v) => setState(() => _kind = v),
                ),
                const SizedBox(height: AppSpacing.x4),
                if (widget.requestId == null)
                  AppTextField(
                    controller: _order,
                    label: 'رقم الطلب',
                    hint: 'اكتب رقم الطلب',
                    suffix: const _OptionalChip(),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.x3),
                    decoration: BoxDecoration(
                      color: AppColors.oak100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'البلاغ مرتبط بالطلب بتاعك',
                      style: AppText.caption,
                    ),
                  ),
                const SizedBox(height: AppSpacing.x4),
                AppTextField(
                  controller: _desc,
                  label: 'الوصف',
                  hint: 'اكتب اللي حصل بالتفصيل، وإحنا هنتواصل معاك.',
                  maxLines: 4,
                  onChanged: (_) => setState(() {}),
                ),
                if (_desc.text.trim().isNotEmpty &&
                    _desc.text.trim().length < 10)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.x1),
                    child: Text(
                      'اكتب ١٠ حروف على الأقل',
                      style: AppText.caption
                          .copyWith(color: AppColors.clay700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          Text('صور (اختياري)', style: AppText.bodyMedium),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: [
              for (var i = 0; i < _photoPaths.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        'file://${_photoPreviews[i]}',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.oak200,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _photoPaths.removeAt(i);
                          _photoPreviews.removeAt(i);
                        }),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.clay700,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(2),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_photoPaths.length < 3)
                InkWell(
                  onTap: _addPhoto,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppColors.oak400,
                        style: BorderStyle.solid,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera_outlined,
                            color: AppColors.oak600),
                        Text('أضف صورة', style: AppText.tiny),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text('تقدر ترفع لحد ٣ صور', style: AppText.caption),
        ],
      ),
    );
  }
}

class _OptionalChip extends StatelessWidget {
  const _OptionalChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('اختياري', style: AppText.caption),
    );
  }
}

/// عن عمران [spec 12j]: brand card + version + privacy link.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: 'عن عمران',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('عمران', style: AppText.brandDisplay),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'صوّر اللي عاجبك، والخبير يحسبهالك بند بند — من الاختيار للتركيب والتوصيل.',
                  style: AppText.body.copyWith(color: AppColors.textBrown),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'من وود للأثاث والتصنيع',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          const AccountSectionLabel('التطبيق'),
          AccountGroup(rows: [
            AccountRow(
              icon: Icons.info_outline,
              label: 'الإصدار',
              trailing: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (_, snap) => Text(
                  snap.data?.version ?? '١.٠.٠',
                  style: AppText.caption,
                ),
              ),
              onTap: null,
            ),
            AccountRow(
              icon: Icons.privacy_tip_outlined,
              label: 'سياسة الخصوصية',
              onTap: () => context.push('/account/legal/privacy'),
            ),
            // Debug-only entry to the request-detail design variants.
            AccountRow(
              icon: Icons.design_services_outlined,
              label: 'معاينة تصميم صفحة الطلب',
              onTap: () => context.push('/request-variants'),
            ),
          ]),
        ],
      ),
    );
  }
}

/// سياسة الاستبدال / الشروط والأحكام / سياسة الخصوصية [spec 12k]:
/// fixed headings + placeholder-marked body until client text arrives.
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.headings,
  });

  final String title;
  final List<String> headings;

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: title,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          for (final h in headings) ...[
            AccountCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h, style: AppText.section),
                  const SizedBox(height: AppSpacing.x2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.x3),
                    decoration: BoxDecoration(
                      color: AppColors.clay100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '[نص مؤقت — يتستبدل بنص العميل]',
                      style: AppText.caption.copyWith(color: AppColors.clay700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
          ],
          const SizedBox(height: AppSpacing.x2),
          Text(
            'آخر تحديث: ${DateFormat('MMMM y', 'ar').format(DateTime.now())}',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
