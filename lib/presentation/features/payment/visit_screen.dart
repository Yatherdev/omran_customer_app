import '../../../core/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/workshop_info.dart';
import 'payment_data.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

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
  List<FreeSlot>? _slots;
  bool _loadingSlots = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    setState(() => _loadingSlots = true);
    try {
      final slots = await ref
          .read(paymentRepositoryProvider)
          .fetchFreeSlots(_day, kind: 'visit');
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _loadingSlots = false;
      });
    } catch (e) {
      logError('visit_screen._loadSlots', e);
      if (!mounted) return;
      setState(() {
        _slots = null;
        _loadingSlots = false;
      });
    }
  }

  void _pickDay(DateTime d) {
    setState(() {
      _day = d;
      _slot = null;
    });
    _loadSlots();
  }

  Future<void> _book() async {
    final slot = _slot;
    if (slot == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(paymentRepositoryProvider)
          .bookSlot(requestId: widget.requestId, kind: 'visit', startsAt: slot);
      if (mounted) {
        context.pushReplacement(
          '/visit/${widget.requestId}/done?id=$id'
          '&date=${_dayKey(_day)}'
          '&time=${DateFormat('HH:mm').format(slot)}',
        );
      }
    } catch (e) {
      if (mounted) {
        final text = e.toString();
        setState(() {
          _busy = false;
          _error = text.contains('slot_full')
              ? 'السلوت ده اتملى. اختار ميعاد تاني.'
              : text.contains('slot_not_free')
              ? 'الميعاد ده مش متاح. اختار ميعاد تاني.'
              : 'مش قادرين نحجز الميعاد، جرّب تاني.';
        });
      }
    }
  }

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(publicConfigProvider).valueOrNull;
    final address = configValueOr(
      config,
      'workshop_address',
      WorkshopInfo.address,
    );
    final hours = configValueOr(config, 'workshop_hours', WorkshopInfo.hours);

    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('كاش في الورشة'),
        iconTheme: const IconThemeData(color: AppColors.heading),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'بتدفع الدفعة الأولى كاش لما تيجي الورشة. اختار اليوم والساعة '
                  'المناسبين وهنأكّد معاك الموعد.',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(12),
                    height: 1.7,
                    color: AppColors.heading,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'العنوان',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(12),
                    color: AppColors.quietText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address.isEmpty ? '—' : address,
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(14),
                    color: AppColors.heading,
                  ),
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.quietLine),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: Text(
                      'افتح في الخرائط',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(12),
                      ),
                    ),
                  ),
                ],
                if (hours.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'مواعيد الورشة',
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(12),
                      color: AppColors.quietText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hours,
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(12),
                      color: AppColors.quietText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaymentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختار ميعاد الزيارة',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                  ),
                ),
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
                        onTap: () => _pickDay(d),
                        child: Container(
                          width: 64,
                          height: 56,
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : AppColors.cardTop,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                toArabicDigits(
                                  DateFormat('EEEE', 'ar').format(d),
                                ),
                                style: TextStyle(
                                  fontFamily: 'IBMPlexSansArabic',
                                  fontSize: context.sizes.f(12),
                                  color: sel
                                      ? AppColors.onDarkSoft
                                      : AppColors.heading,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.day}/${d.month}',
                                style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: context.sizes.f(12),
                                  fontWeight: FontWeight.w700,
                                  color: sel
                                      ? AppColors.onDarkSoft
                                      : AppColors.heading,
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
                if (_loadingSlots)
                  const Center(child: CircularProgressIndicator())
                else if (_slots == null || _slots!.isEmpty)
                  Text(
                    'مفيش مواعيد متاحة في اليوم ده. اختار يوم تاني.',
                    style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(12),
                      color: AppColors.quietText,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _slots!)
                        OutlinedButton(
                          onPressed: s.isFull
                              ? null
                              : () => setState(() => _slot = s.startsAt),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: _slot == s.startsAt
                                ? AppColors.cardTop
                                : null,
                            side: BorderSide(
                              color: _slot == s.startsAt
                                  ? AppColors.primary
                                  : AppColors.quietLine,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            '${toArabicDigits(DateFormat('h:mm a', 'ar').format(s.startsAt))}'
                            '${s.isFull ? ' · ممتلئ' : ''}',
                            style: TextStyle(
                              fontFamily: 'IBMPlexSansArabic',
                              fontSize: context.sizes.f(12),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'IBMPlexSansArabic',
                fontSize: context.sizes.f(12),
                color: AppColors.deepError,
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: _slot == null || _busy ? null : _book,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.sheetBorder,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onDarkSoft,
                      ),
                    )
                  : Text(
                      'ابعت طلب الموعد',
                      style: TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: context.sizes.f(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.onDarkSoft,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
