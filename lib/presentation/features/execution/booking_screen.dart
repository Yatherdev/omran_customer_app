import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/execution_repository.dart';
import '../../../data/models.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/inputs.dart';

final _bookingsProvider = FutureProvider.family<List<Booking>, String>(
  (ref, requestId) =>
      ref.watch(executionRepositoryProvider).fetchBookings(requestId),
);

String bookingKindLabel(String k) => switch (k) {
      'expert_meeting' => 'مقابلة خبير',
      _ => 'زيارة الورشة',
    };

String bookingStatusLabel(String s) => switch (s) {
      'confirmed' => 'متأكد',
      'done' => 'اتعمل',
      'cancelled' => 'ملغي',
      _ => 'بانتظار التأكيد',
    };

/// C11 حجز موعد [p32]: visit type, day picker (next 14 days), time slots,
/// confirm + upcoming bookings list.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  String _kind = 'workshop_visit';
  DateTime? _day;
  String? _slot; // '10:00' etc, local time on _day
  final _note = TextEditingController();
  bool _saving = false;

  static const _slots = ['10:00', '12:30', '15:00', '17:30'];

  List<DateTime> get _days => [
        for (var i = 1; i <= 14; i++)
          DateTime.now().add(Duration(days: i)),
      ];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _book() async {
    final day = _day;
    final slot = _slot;
    if (day == null || slot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختار اليوم والوقت الأول')),
      );
      return;
    }
    final parts = slot.split(':');
    final at = DateTime(
      day.year, day.month, day.day,
      int.parse(parts[0]), int.parse(parts[1]),
    );
    setState(() => _saving = true);
    try {
      await ref.read(executionRepositoryProvider).createBooking(
            requestId: widget.requestId,
            kind: _kind,
            scheduledAt: at,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      ref.invalidate(_bookingsProvider(widget.requestId));
      if (mounted) {
        setState(() {
          _saving = false;
          _day = null;
          _slot = null;
          _note.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('طلبك اتسجل، هيأكدولك الموعد')),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(_bookingsProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('حجز موعد')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          // Kind picker.
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.x3),
            child: Column(
              children: [
                _KindTile(
                  icon: Icons.factory_outlined,
                  title: 'زيارة الورشة',
                  sub: 'شوف الخامات والتنفيذ',
                  selected: _kind == 'workshop_visit',
                  onTap: () => setState(() => _kind = 'workshop_visit'),
                ),
                const SizedBox(height: AppSpacing.x2),
                _KindTile(
                  icon: Icons.person_outline,
                  title: 'مقابلة خبير',
                  sub: 'في موقعك',
                  selected: _kind == 'expert_meeting',
                  onTap: () => setState(() => _kind = 'expert_meeting'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),

          // Day picker: next 14 days.
          Text('اختار اليوم', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _days.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: AppSpacing.x2),
              itemBuilder: (_, i) {
                final d = _days[i];
                final sel = _day != null &&
                    _day!.year == d.year &&
                    _day!.month == d.month &&
                    _day!.day == d.day;
                return InkWell(
                  onTap: () => setState(() {
                    _day = d;
                    _slot = null;
                  }),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 56,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.buttonBrown : AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? AppColors.buttonBrown : AppColors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('E', 'ar').format(d),
                          style: AppText.tiny.copyWith(
                            color: sel ? AppColors.oak200 : AppColors.textBrown,
                          ),
                        ),
                        Text(
                          '${d.day}',
                          style: AppText.section.copyWith(
                            color: sel ? AppColors.white : AppColors.deepText,
                          ),
                        ),
                        Text(
                          DateFormat('MMM', 'ar').format(d),
                          style: AppText.tiny.copyWith(
                            color: sel ? AppColors.oak200 : AppColors.textBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.x4),

          // Time slots.
          Text('الأوقات المتاحة', style: AppText.section),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: [
              for (final slot in _slots)
                ChoiceChip(
                  label: Text(slot),
                  selected: _slot == slot,
                  onSelected: (_) => setState(() => _slot = slot),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          AppTextField(
            controller: _note,
            label: 'ملاحظة (اختياري)',
            hint: 'أي تفاصيل تحب نقولها للموظف',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.x4),
          AppButton(
            label: 'تأكيد الموعد',
            isLoading: _saving,
            onPressed: _book,
          ),
          const SizedBox(height: AppSpacing.x5),

          // Existing bookings.
          bookings.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (items) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('مواعيدك', style: AppText.section),
                  const SizedBox(height: AppSpacing.x3),
                  for (final b in items) ...[
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.x3),
                      child: Row(
                        children: [
                          Icon(
                            b.kind == 'workshop_visit'
                                ? Icons.factory_outlined
                                : Icons.person_outline,
                            color: AppColors.textBrown,
                          ),
                          const SizedBox(width: AppSpacing.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bookingKindLabel(b.kind),
                                  style: AppText.bodyMedium,
                                ),
                                Text(
                                  DateFormat('d MMM y · hh:mm a', 'ar')
                                      .format(DateTime.parse(b.scheduledAt)
                                          .toLocal()),
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            bookingStatusLabel(b.status),
                            style: AppText.tiny.copyWith(
                              color: b.status == 'confirmed'
                                  ? AppColors.sage700
                                  : AppColors.textBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x3),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.x6),
        ],
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({
    required this.icon,
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.x3),
        decoration: BoxDecoration(
          color: selected ? AppColors.oak100 : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.buttonBrown : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textBrown),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodyMedium),
                  Text(sub, style: AppText.caption),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? AppColors.buttonBrown : AppColors.oak400,
            ),
          ],
        ),
      ),
    );
  }
}
