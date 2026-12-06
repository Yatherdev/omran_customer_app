import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';

/// Design preview for the request detail page — three layout variants
/// rendered with mock data so the owner can pick a direction.
/// Route: /request-variants (debug builds only).
class RequestDetailVariantsScreen extends StatefulWidget {
  const RequestDetailVariantsScreen({super.key});

  @override
  State<RequestDetailVariantsScreen> createState() =>
      _RequestDetailVariantsScreenState();
}

class _RequestDetailVariantsScreenState
    extends State<RequestDetailVariantsScreen> {
  int _variant = 0;

  static const _names = ['أ', 'ب', 'ج'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text('تصميم صفحة الطلب', style: AppText.section),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<int>(
              segments: [
                for (var i = 0; i < 3; i++)
                  ButtonSegment(value: i, label: Text('التصميم ${_names[i]}')),
              ],
              selected: {_variant},
              onSelectionChanged: (s) => setState(() => _variant = s.first),
            ),
          ),
        ),
      ),
      body: switch (_variant) {
        0 => const _VariantA(),
        1 => const _VariantB(),
        _ => const _VariantC(),
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Shared mock pieces
// ---------------------------------------------------------------------------

const _category = 'مطابخ';
const _statusLabel = 'عرض سعر جاهز';
const _date = '5 ديسمبر 2025';
const _workType = 'كونتر · متوسط';

Widget _mockPhoto({required int seed, double? height}) {
  final hues = [AppColors.oak200, AppColors.sage300, AppColors.infoChipBg];
  return Container(
    height: height,
    decoration: BoxDecoration(
      color: hues[seed % hues.length],
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Icon(Icons.image_outlined,
        color: AppColors.textBrown, size: 28),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _statusLabel,
        style: AppText.caption.copyWith(
          color: AppColors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({this.horizontal = false});

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final photos = [for (var i = 0; i < 4; i++) _mockPhoto(seed: i)];
    if (horizontal) {
      return SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: photos.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => i == photos.length
              ? _AddPhotoTile()
              : SizedBox(width: 120, child: photos[i]),
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1,
      children: [...photos, _AddPhotoTile()],
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hairline),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 22, color: AppColors.primary),
          SizedBox(height: 4),
          Text('أضف صورة', style: TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

class _ActionList extends StatelessWidget {
  const _ActionList({this.compact = false});

  final bool compact;

  static const _actions = [
    (Icons.chat_bubble_outline, 'محادثة مع الفريق'),
    (Icons.request_quote_outlined, 'عرض السعر'),
    (Icons.description_outlined, 'العقد'),
    (Icons.payments_outlined, 'المدفوعات'),
    (Icons.event_available_outlined, 'حجز الزيارة'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (icon, label) in _actions)
          Padding(
            padding: EdgeInsets.only(bottom: compact ? 6 : 10),
            child: compact
                ? _ActionChip(icon: icon, label: label)
                : _ActionRow(icon: icon, label: label),
          ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.bodyMedium)),
          const Icon(Icons.chevron_left, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(label, style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.cancel_outlined, size: 18),
        label: const Text('إلغاء الطلب'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Variant A — بطاقة رئيسية داكنة + أقسام
// ---------------------------------------------------------------------------

class _VariantA extends StatelessWidget {
  const _VariantA();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        // Dark hero card with status
        AppCard(
          padding: EdgeInsets.zero,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.heroGradientStart, AppColors.heroGradientEnd],
              ),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(_category,
                          style: AppText.title.copyWith(
                              color: AppColors.white)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(_statusLabel,
                          style: AppText.caption.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('$_workType · $_date',
                    style: AppText.caption.copyWith(color: AppColors.oak200)),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الصور', style: AppText.section),
              const SizedBox(height: 12),
              const _PhotoStrip(horizontal: true),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        const _ActionList(),
        const SizedBox(height: AppSpacing.x4),
        const _CancelButton(),
        const SizedBox(height: AppSpacing.x8),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Variant B — خط زمني للحالة + شبكة صور
// ---------------------------------------------------------------------------

class _VariantB extends StatelessWidget {
  const _VariantB();

  static const _steps = [
    ('تم استلام الطلب', '5 ديسمبر'),
    ('عرض السعر', '8 ديسمبر'),
    ('التوقيع على العقد', '—'),
    ('الإنتاج والتسليم', '—'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_category, style: AppText.section),
                        const SizedBox(height: 4),
                        Text('$_workType · $_date', style: AppText.caption),
                      ],
                    ),
                  ),
                  const _StatusPill(),
                ],
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < _steps.length; i++)
                _TimelineRow(
                  title: _steps[i].$1,
                  date: _steps[i].$2,
                  done: i < 1,
                  current: i == 1,
                  last: i == _steps.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('الصور', style: AppText.section)),
                  Text('4 صور', style: AppText.caption),
                ],
              ),
              const SizedBox(height: 12),
              const _PhotoStrip(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        const _ActionList(compact: true),
        const SizedBox(height: AppSpacing.x4),
        const _CancelButton(),
        const SizedBox(height: AppSpacing.x8),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.title,
    required this.date,
    required this.done,
    required this.current,
    required this.last,
  });

  final String title;
  final String date;
  final bool done;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final nodeColor = done || current ? AppColors.primary : AppColors.hairline;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeColor,
                    border: current
                        ? Border.all(color: AppColors.accentGold, width: 3)
                        : null,
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 9, color: Colors.white)
                      : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? AppColors.primary : AppColors.hairline,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.bodyMedium.copyWith(
                        color: done || current
                            ? AppColors.heading
                            : AppColors.muted,
                        fontWeight:
                            current ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  Text(date, style: AppText.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Variant C — تصميم تحريري بسيط: عنوان كبير + شريط صور + شريط إجراءات ثابت
// ---------------------------------------------------------------------------

class _VariantC extends StatelessWidget {
  const _VariantC();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              // Big editorial header — no card
              Text('طلبك', style: AppText.caption),
              const SizedBox(height: 4),
              Text(_category, style: AppText.display),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const _StatusPill(),
                  Text('$_workType · $_date', style: AppText.caption),
                ],
              ),
              const SizedBox(height: AppSpacing.x5),
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 5,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => i == 4
                      ? SizedBox(width: 84, child: _AddPhotoTile())
                      : SizedBox(width: 84, child: _mockPhoto(seed: i)),
                ),
              ),
              const SizedBox(height: AppSpacing.x5),
              // Info rows without cards
              _InfoRow(icon: Icons.straighten, label: 'نوع الشغل', value: _workType),
              _InfoRow(icon: Icons.calendar_today_outlined, label: 'تاريخ الطلب', value: _date),
              _InfoRow(icon: Icons.photo_library_outlined, label: 'عدد الصور', value: '4 صور'),
            ],
          ),
        ),
        // Fixed bottom action bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('إلغاء'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: AppButton(
                        label: 'عرض السعر',
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          Text(label, style: AppText.caption),
          const Spacer(),
          Text(value, style: AppText.bodyMedium),
        ],
      ),
    );
  }
}
