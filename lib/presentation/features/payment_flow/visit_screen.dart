import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;

import 'payment_flow_data.dart';

// ---------------------------------------------------------------------------
// S7 — cash at workshop: pick a visit slot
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
  DateTime? _slot;
  bool _busy = false;
  String? _error;
  List<VisitSlot>? _slots;

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadSlots() async {
    try {
      final slots = await ref
          .read(paymentRepositoryProvider)
          .getVisitSlots(_dayKey(_day));
      if (mounted) setState(() => _slots = slots);
    } catch (_) {
      if (mounted) setState(() => _slots = const []);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _book() async {
    final payment = await ref
        .read(paymentRepositoryProvider)
        .fetchDepositPayment(widget.requestId);
    final slot = _slot;
    if (payment == null || slot == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final booking = await ref.read(paymentRepositoryProvider).bookVisit(
            paymentId: payment.id,
            slotStart: slot,
          );
      ref.invalidate(depositPaymentProvider(widget.requestId));
      if (mounted) {
        context.pushReplacement(
          '/visit/${widget.requestId}/done?code=${booking.code}'
          '&start=${booking.slotStart.toIso8601String()}'
          '&end=${booking.slotEnd.toIso8601String()}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().contains('slot_taken')
              ? 'ميعاد الزيارة اتاخد، اختار ميعاد تاني'
              : 'حصلت مشكلة، حاول تاني';
        });
        _loadSlots();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(depositPaymentProvider(widget.requestId)).valueOrNull;
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final amount = payment?.amountEgp ?? 0;
    final address = configValue(config, 'workshop_address');
    final hours = configValue(config, 'workshop_hours');
    final slots = _slots;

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
                  'بتدفع المقدم كاش لما تيجي الورشة.',
                  style: TextStyle(
                      fontFamily: Q.plex,
                      fontSize: 11,
                      height: 1.7,
                      color: Q.ink),
                ),
                const SizedBox(height: 12),
                Text(egpText(amount),
                    style: const TextStyle(
                        fontFamily: Q.amiri,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Q.primary)),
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
                const Text('اختر ميعاد الزيارة',
                    style: TextStyle(
                        fontFamily: Q.plex,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Q.ink)),
                const SizedBox(height: 12),
                // Next 7 days strip
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 7,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = DateTime.now().add(Duration(days: i));
                      final sel = _sameDay(d, _day);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _day = d;
                            _slot = null;
                            _slots = null;
                          });
                          _loadSlots();
                        },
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
                if (slots == null)
                  const Center(
                      child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ))
                else if (slots.isEmpty)
                  const Text('مفيش مواعيد متاحة في اليوم ده',
                      style: TextStyle(
                          fontFamily: Q.plex,
                          fontSize: 8.8,
                          color: Q.quiet))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in slots)
                        _SlotChip(
                          slot: s,
                          selected: _slot == s.start,
                          onTap: s.available
                              ? () => setState(() => _slot = s.start)
                              : null,
                        ),
                    ],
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
              onPressed: _slot == null || _busy ? null : _book,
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
                  : const Text('تأكيد الزيارة',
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

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final VisitSlot slot;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('h:mm a', 'en').format(slot.start);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected
              ? Q.primary
              : slot.available
                  ? Q.tile
                  : Q.page,
          borderRadius: BorderRadius.circular(999),
          border: slot.available && !selected
              ? Border.all(color: Q.dash, style: BorderStyle.solid)
              : null,
        ),
        child: Center(
          child: Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Text(
              time,
              style: TextStyle(
                fontFamily: Q.amiri,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Q.btnText
                    : slot.available
                        ? Q.ink
                        : Q.quiet,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

