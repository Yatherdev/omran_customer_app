import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'payment_flow_data.dart';

// ---------------------------------------------------------------------------
// S7 — cash at workshop: request a visit date + time (staff confirms)
// ---------------------------------------------------------------------------

class WorkshopVisitScreen extends ConsumerStatefulWidget {
  const WorkshopVisitScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<WorkshopVisitScreen> createState() =>
      _WorkshopVisitScreenState();
}

class _WorkshopVisitScreenState extends ConsumerState<WorkshopVisitScreen> {
  DateTime _day = DateTime.now();
  TimeOfDay? _time;
  bool _busy = false;
  String? _error;

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _book() async {
    final time = _time;
    if (time == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await ref.read(paymentRepositoryProvider).requestBooking(
            requestId: widget.requestId,
            kind: 'visit',
            date: _day,
            time: time,
          );
      if (mounted) {
        context.pushReplacement(
          '/visit/${widget.requestId}/done?id=$id'
          '&date=${_dayKey(_day)}'
          '&time=${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().contains('booking_exists')
              ? 'عندك موعد زيارة مطلوب قبل كده، استنى تأكيده'
              : 'حصلت مشكلة، حاول تاني';
        });
      }
    }
  }

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final address = configValue(config, 'workshop_address');
    final hours = configValue(config, 'workshop_hours');

    return Scaffold(
      backgroundColor: Q.page,
      appBar: AppBar(
        backgroundColor: Q.sheet,
        title: const Text('كاش في الورشة'),
        iconTheme: const IconThemeData(color: Q.ink),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'بتدفع المقدم كاش لما تيجي الورشة. اختار اليوم والساعة '
                  'المناسبين وهنأكّد معاك الموعد.',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      height: 1.7,
                      color: Q.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('العنوان',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 8.4,
                        color: Q.label)),
                const SizedBox(height: 4),
                Text(address.isEmpty ? '—' : address,
                    style: const TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        color: Q.ink)),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Q.primary,
                      side: const BorderSide(color: Q.btnLine),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('افتح في الخرائط',
                        style: TextStyle(
                            fontFamily: Q.plex, fontSize: 11)),
                  ),
                ],
                if (hours.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('مواعيد الورشة',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 8.4,
                          color: Q.label)),
                  const SizedBox(height: 4),
                  Text(hours,
                      style: const TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 9,
                          color: Q.label)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('اختار ميعاد الزيارة',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Q.ink)),
                const SizedBox(height: 12),
                // Next 14 days strip
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 14,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = DateTime.now().add(Duration(days: i));
                      final sel = _sameDay(d, _day);
                      return GestureDetector(
                        onTap: () => setState(() => _day = d),
                        child: Container(
                          width: 64,
                          height: 56,
                          decoration: BoxDecoration(
                            color: sel ? Q.primary : Q.tile,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('EEEE', 'ar').format(d),
                                style: TextStyle(
                                  fontFamily: Q.plex,
                                  fontSize: 8.4,
                                  color: sel ? Q.btnText : Q.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.day}/${d.month}',
                                style: TextStyle(
                                  fontFamily: Q.amiri,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Q.btnText : Q.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(
                    _time == null
                        ? 'اختار الساعة'
                        : 'الساعة: ${_time!.format(context)}',
                    style: const TextStyle(fontFamily: Q.plex, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Q.primary,
                    side: const BorderSide(color: Q.btnLine),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: Q.plex, fontSize: 9.5, color: Q.fail)),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Q.page,
            border: Border(top: BorderSide(color: Q.barLine)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _time == null || _busy ? null : _book,
              style: FilledButton.styleFrom(
                backgroundColor: Q.primary,
                disabledBackgroundColor: Q.sheetBorder,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Q.btnText))
                  : const Text('إرسال طلب الموعد',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Q.btnText)),
            ),
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
