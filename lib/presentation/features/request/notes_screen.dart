// Notes + appointment on one screen: free-text notes on top, the visit slot
// underneath. «زيارة قياس» is the only appointment type; the chosen day and
// time are saved as a real bookings row (kind 'measurement').
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/payment_repository.dart';
import '../../../data/request_repository.dart';
import '../../../theme/app_tokens.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_chip.dart';
import '../../../widgets/app_field.dart';
import '../../../widgets/app_flow_scaffold.dart';
import '../../../widgets/app_hero.dart';
import '../../../widgets/app_section_label.dart';
import 'full_furnishing_journey.dart';
import 'order_steps.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _notes = TextEditingController();
  bool _nearestSlot = true;
  bool _saving = false;
  bool _loading = true;
  String? _error;

  /// اليوم والساعة المختارين، وموعد الزيارة المحفوظ على الطلب لو موجود.
  DateTime? _day;
  TimeOfDay? _time;
  Map<String, dynamic>? _booking;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// بيقرا الملاحظات وموعد الزيارة المحفوظين — الرجوع للشاشة بيعرضهم تاني.
  Future<void> _load() async {
    try {
      final repo = ref.read(requestRepositoryProvider);
      final request = await repo.fetchRequest(widget.requestId);
      final bookings = await ref
          .read(paymentRepositoryProvider)
          .fetchBookings(widget.requestId);
      Map<String, dynamic>? booking;
      for (final b in bookings) {
        final status = b['status'] as String?;
        if (b['kind'] == 'measurement' &&
            (status == 'requested' || status == 'confirmed')) {
          booking = b;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _notes.text = (request?['notes'] as String?) ?? '';
        _booking = booking;
        if (booking != null) {
          _day = DateTime.tryParse('${booking['scheduled_date']}');
          _time = _parseTime('${booking['scheduled_time']}');
          _nearestSlot = false;
        } else {
          // «أقرب ميعاد متاح» معناها النهارده — والساعة لسه على العميل.
          final now = DateTime.now();
          _day = DateTime(now.year, now.month, now.day);
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  TimeOfDay? _parseTime(String raw) {
    final parts = raw.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );
    if (picked != null && mounted) {
      setState(() {
        _nearestSlot = false;
        _day = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  String get _dayLabel => _day == null
      ? '—'
      : DateFormat('EEEE d MMMM y', 'ar').format(_day!);

  String get _timeLabel =>
      _time == null ? '—' : _time!.format(context);

  Future<void> _continue() async {
    setState(() => _saving = true);
    try {
      final text = _notes.text.trim();
      await ref.read(requestRepositoryProvider).updateFields(widget.requestId, {
        'notes': text.isEmpty ? null : text,
      });
      // الموعد اختياري: بيتحجز بس لو فيه يوم ووقت ومفيش حجز measurement.
      // فشل الحجز مش بيضيّع الملاحظات ومش بيوقف العميل —
      // booking_exists يعني إن فيه حجز خلاص فبنكمّل عادي.
      final day = _day;
      final time = _time;
      if (_booking == null && day != null && time != null) {
        try {
          await ref.read(paymentRepositoryProvider).requestBooking(
                requestId: widget.requestId,
                kind: 'measurement',
                date: day,
                time: time,
              );
        } catch (e) {
          final msg = e.toString();
          if (msg.contains('booking_exists')) {
            await _load();
          } else if (mounted) {
            setState(() {
              _error = msg.contains('bad_date')
                  ? 'اختار يوم جاي'
                  : 'حصلت مشكلة، حاول تاني';
            });
            return;
          }
        }
      }
      if (!mounted) return;
      context.push('/request/${widget.requestId}/budget');
    } catch (_) {
      if (mounted) setState(() => _error = 'مش قادرين نحفظ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final single = ref.watch(fullFurnishingProvider).mode ==
        OrderJourneyMode.single;
    return AppFlowScaffold(
      title: 'ملاحظاتك وموعدك',
      steps: single ? OrderSteps.singleRoom : OrderSteps.room,
      step: single ? 8 : 5,
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHero(
            title: 'ملاحظاتك وموعدك',
            message: 'اكتب اللي في دماغك بكلامك، واختار ميعاد الزيارة. الاتنين في صفحة واحدة.',
          ),
          const SizedBox(height: AppSpace.blockGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('ملاحظاتك', style: AppType.bodyStrong)),
                    const AppPill(label: 'اختياري'),
                  ],
                ),
                const SizedBox(height: AppSpace.x2),
                AppTextField(
                  controller: _notes,
                  hint: 'اكتب هنا…',
                  maxLines: 4,
                  maxLength: 500,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.blockGap),
          const AppSectionLabel('الموعد'),
          const SizedBox(height: AppSpace.x2),
          AppCard(
            child: Column(
              children: [
                const AppKeyValueRow(label: 'نوع الموعد', value: 'زيارة قياس'),
                const AppDivider(),
                AppKeyValueRow(label: 'اليوم', value: _dayLabel),
                const AppDivider(),
                InkWell(
                  onTap: _booking == null && !_saving ? _pickTime : null,
                  child: AppKeyValueRow(
                    label: 'الساعة',
                    value: _timeLabel,
                  ),
                ),
                const SizedBox(height: AppSpace.x2),
                Row(
                  children: [
                    AppChip(
                      label: 'أقرب ميعاد متاح',
                      selected: _nearestSlot,
                      onTap: _booking == null && !_saving
                          ? () {
                              final now = DateTime.now();
                              setState(() {
                                _nearestSlot = true;
                                _day = DateTime(
                                    now.year, now.month, now.day);
                              });
                            }
                          : null,
                    ),
                    const SizedBox(width: AppSpace.x2),
                    AppChip(
                      label: 'اختار يوم تاني',
                      selected: !_nearestSlot,
                      onTap: _booking == null && !_saving ? _pickDay : null,
                    ),
                  ],
                ),
                if (_booking != null) ...[
                  const SizedBox(height: AppSpace.x2),
                  Text(
                    _booking?['status'] == 'confirmed'
                        ? 'الموعد مؤكد'
                        : 'بانتظار تأكيد الورشة',
                    style:
                        AppType.caption.copyWith(color: AppColors.ink2),
                  ),
                ],
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.x2),
            Text(_error!, style: AppType.caption.copyWith(color: AppColors.danger)),
          ],
        ],
      ),
      primary: AppButton(
        label: 'كمّل',
        onPressed: _saving || _loading ? null : _continue,
      ),
      secondary: AppButtonSecondary(
        label: 'تخطّى الملاحظات',
        onPressed: _saving || _loading
            ? null
            : () => context.push('/request/${widget.requestId}/budget'),
      ),
    );
  }
}
