import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'account_scaffold.dart';

/// المفضلة [spec 12f]: saved products grid + approved empty state.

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

