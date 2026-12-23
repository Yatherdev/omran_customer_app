import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_failure.dart';
import '../../../../core/formatters.dart';
import '../../../../core/theme/theme.dart';
import '../../../../data/inspection_repository.dart';
import '../../../../widgets/omran_dialogs.dart';
import 'space_photos_block.dart';

const _openStatuses = {
  'submitted',
  'in_review',
  'awaiting_customer',
  'quoted',
  'negotiating',
  'verification_requested',
  'awaiting_contract',
};

class InspectionCard extends ConsumerStatefulWidget {
  const InspectionCard({
    super.key,
    required this.requestId,
    required this.request,
    this.fieldRows = const <Map<String, dynamic>>[],
  });

  final String requestId;
  final Map<String, dynamic> request;
  final List<Map<String, dynamic>> fieldRows;

  @override
  ConsumerState<InspectionCard> createState() => _InspectionCardState();
}

class _InspectionCardState extends ConsumerState<InspectionCard> {
  bool _busy = false;

  String get _status => widget.request['status'] as String? ?? '';
  bool get _needsInspection => widget.request['needs_inspection'] == true;
  bool get _quoteIsFinal => widget.request['quote_is_final'] == true;

  @override
  Widget build(BuildContext context) {
    if (!_openStatuses.contains(_status)) return const SizedBox.shrink();

    final booking = ref.watch(requestInspectionProvider(widget.requestId));
    return booking.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (row) {
        final content = _contentFor(row);
        if (content == null) return const SizedBox.shrink();
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: content,
          ),
        );
      },
    );
  }

  Widget? _contentFor(Map<String, dynamic>? row) {
    final bookingStatus = row?['status'] as String?;
    final pending =
        bookingStatus == 'requested' || bookingStatus == 'confirmed';
    final done = bookingStatus == 'done';
    final missed = bookingStatus == 'missed';
    final canChange = row?['can_change'] != false;
    final canCancel = row?['can_cancel'] != false;

    if (missed) {
      // الميعاد عدّى من غير تنفيذ: بنقولها صريح وبنطلب ميعاد جديد.
      return _shell(
        icon: Icons.event_busy_outlined,
        tint: AppColors.warm,
        title: 'الميعاد فات',
        lines: [
          if (row?['scheduled_date'] != null)
            'كان يوم ${_dayLabel(row!['scheduled_date'] as String)}',
          'المعاينة ماتنفذتش في الميعاد ده. اطلب ميعاد جديد ونأكدلك.',
        ],
        actions: [
          _InspectionSecondaryCta(
            label: 'اطلب ميعاد جديد',
            expand: false,
            onPressed: _busy ? null : () => _openSheet(cancelFirst: row),
          ),
        ],
      );
    }

    if (done) {
      // المعاينة خلصت: الكارت بيسيب صفحة الطلب ويروح «المراجعة الفنية».
      return null;
    }

    // ميعاد اقترحته الشركة: القرار في نفس الكارت — موافقة أو رفض.
    if (pending && row?['proposed_date'] != null) {
      return _shell(
        icon: Icons.edit_calendar_outlined,
        tint: AppColors.accentGold,
        title: 'ميعاد مقترح من الشركة',
        lines: [
          'المقترح: ${_whenLabel(row!['proposed_date'] as String?, row['proposed_time'] as String?)}',
          if (row['scheduled_date'] != null)
            'الحالي: ${_whenLabel(row['scheduled_date'] as String?, row['scheduled_time'] as String?)}',
        ],
        primary: _InspectionCta(
          label: 'أوافق على الميعاد',
          icon: Icons.check_circle_outline,
          loading: _busy,
          onPressed: _busy ? null : () => _answerProposal(row, accept: true),
        ),
        secondary: _InspectionSecondaryCta(
          label: 'أرفض وأقترح ميعاد تاني',
          onPressed: _busy ? null : () => _answerProposal(row, accept: false),
        ),
      );
    }

    if (pending) {
      final isConfirmed = bookingStatus == 'confirmed';
      return _shell(
        icon: Icons.event_available_outlined,
        tint: isConfirmed ? AppColors.sage600 : AppColors.accentGold,
        title: isConfirmed ? 'المعاينة متأكدة' : 'معاينة مطلوبة',
        lines: [
          'يوم ${_dayLabel(row?['scheduled_date'] as String?)}',
          if ((row?['address_ar'] as String?)?.trim().isNotEmpty ?? false)
            row!['address_ar'] as String,
          isConfirmed
              ? 'مهندس الشركة هيوصلك في الميعاد ده.'
              : 'في انتظار تأكيد الشركة للميعاد.',
        ],
        actions: [
          // التغيير والإلغاء من العميل قبل ٢٤ ساعة من الميعاد. بعد كده
          // السطر بيوضّح إن الشركة هي اللي بتعيد الجدولة.
          if (canChange)
            _InspectionSecondaryCta(
              label: 'تغيير الميعاد',
              expand: false,
              onPressed: _busy ? null : () => _openSheet(reschedule: row),
            ),
          if (!isConfirmed && canCancel)
            _InspectionSecondaryCta(
              label: 'إلغاء',
              expand: false,
              onPressed: _busy ? null : () => _cancel(row?['id'] as String?),
            ),
          if (!canChange)
            const _LockedNote(),
        ],
      );
    }

    if (_needsInspection) {
      final note = (widget.request['inspection_note'] as String?)?.trim();
      return _shell(
        icon: Icons.straighten_outlined,
        tint: AppColors.warm,
        title: 'محتاجين معاينة قبل السعر النهائي',
        lines: [
          if (note != null && note.isNotEmpty) note,
        ],
        steps: const [
          'تحجز يوم المعاينة والعنوان',
          'بنزور المكان ونأكد المقاسات',
          'بنبعت لك السعر النهائي',
        ],
        primary: _InspectionCta(
          label: 'احجز معاينة',
          icon: Icons.calendar_today_outlined,
          loading: _busy,
          onPressed: _busy ? null : () => _openSheet(),
        ),
        secondary: _InspectionSecondaryCta(
          label: 'عندي المقاسات الحقيقية',
          onPressed: _busy ? null : _openMeasurements,
        ),
      );
    }

    if (!_quoteIsFinal) {
      return _shell(
        icon: Icons.straighten_outlined,
        tint: AppColors.muted,
        title: 'تحب نظبط السعر النهائي؟',
        lines: const [
          'السعر اللي وصلك تقديري. لو حابب، احجز معاينة والمهندس يشوف المكان ويأكد المقاسات.',
        ],
        primary: _InspectionCta(
          label: 'احجز معاينة',
          icon: Icons.calendar_today_outlined,
          loading: _busy,
          onPressed: _busy ? null : () => _openSheet(),
        ),
      );
    }

    return null;
  }

  Widget _shell({
    required IconData icon,
    required Color tint,
    required String title,
    List<String> lines = const <String>[],
    List<String> steps = const <String>[],
    List<Widget> actions = const <Widget>[],
    Widget? primary,
    Widget? secondary,
  }) {
    final text = AppText.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s18),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // رأس البطاقة بنفس رأس شيت المقاسات اللي بتفتح منها: مربع ٣٨
          // بلون الخطوة، والأيقونة بلون الحالة جواه. المربع والعنوان في نص
          // ارتفاع بعض، مش المربع طايح تحت السطر الأول.
          Row(
            children: [
              Container(
                width: AppSize.sheetHeadTile,
                height: AppSize.sheetHeadTile,
                decoration: BoxDecoration(
                  color: AppColors.stepTint,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Icon(icon, size: AppSize.sheetHeadGlyph, color: tint),
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: text.sectionTitle.copyWith(color: AppColors.heading),
                ),
              ),
            ],
          ),
          for (final line in lines) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              line,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: text.body.copyWith(color: AppColors.body),
            ),
          ],
          if (steps.isNotEmpty) const SizedBox(height: AppSpace.s16),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(
                  bottom: i == steps.length - 1 ? 0 : AppSpace.s12),
              child: _InspectionStep(index: i + 1, label: steps[i]),
            ),
          if (primary != null) ...[
            const SizedBox(height: AppSpace.s16),
            primary,
          ],
          if (secondary != null) ...[
            const SizedBox(height: AppSpace.s10),
            secondary,
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s16),
            Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }

  /// [reschedule] = تعديل نفس الحجز (customer_reschedule_inspection).
  /// [cancelFirst] = إلغاء حجز ميعاده فات وبعدها طلب ميعاد جديد.
  Future<void> _openSheet({
    Map<String, dynamic>? cancelFirst,
    Map<String, dynamic>? reschedule,
  }) async {
    final picked = await showModalBottomSheet<_InspectionDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InspectionSheet(
        initialAddress: (widget.request['area_text'] as String?) ??
            (widget.request['address'] as String?) ??
            '',
      ),
    );
    if (picked == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(inspectionRepositoryProvider);
      if (reschedule != null && reschedule['id'] != null) {
        // نفس الحجز بيتغيّر — مفيش إلغاء ولا صف جديد.
        await repo.reschedule(
          reschedule['id'] as String,
          picked.date,
          time: picked.time,
        );
      } else {
        if (cancelFirst != null && cancelFirst['id'] != null) {
          await repo.cancel(cancelFirst['id'] as String);
        }
        await repo.request(
          widget.requestId,
          picked.date,
          picked.address,
          picked.note,
          time: picked.time,
        );
      }
      ref.invalidate(requestInspectionProvider(widget.requestId));
      if (mounted) {
        showOmranToast(
          context,
          reschedule != null
              ? 'تم تغيير الميعاد، والشركة هتأكده.'
              : 'تم إرسال طلب المعاينة، والشركة هتأكد الميعاد.',
        );
      }
    } catch (e) {
      // كود الخادم (inspection_exists / bad_date / address_required …) ليه
      // رسالة عربية محددة في failureFrom، والعميل لازم يعرف غلطه في إيه.
      final failure = failureFrom(e, operation: 'request_inspection');
      if (mounted) showOmranToast(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _answerProposal(Map<String, dynamic> row, {required bool accept}) async {
    final id = row['id'] as String?;
    if (id == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(inspectionRepositoryProvider)
          .answerProposal(id, accept: accept);
      ref.invalidate(requestInspectionProvider(widget.requestId));
      if (accept) {
        if (mounted) showOmranToast(context, 'اتأكد الميعاد الجديد.');
      } else {
        // الرفض بيلغي الحجز، والعميل بيقترح ميعاد بنفسه من نفس الكارت.
        if (!mounted) return;
        setState(() => _busy = false);
        await _openSheet();
        return;
      }
    } catch (e) {
      final failure = failureFrom(e, operation: 'answer_inspection_proposal');
      if (mounted) showOmranToast(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(String? bookingId) async {
    if (bookingId == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(inspectionRepositoryProvider).cancel(bookingId);
      ref.invalidate(requestInspectionProvider(widget.requestId));
      if (mounted) showOmranToast(context, 'اتلغت المعاينة.');
    } catch (e) {
      final failure = failureFrom(e, operation: 'cancel_inspection');
      if (mounted) showOmranToast(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openMeasurements() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MeasurementsSheet(
        rows: widget.fieldRows,
        requestId: widget.requestId,
      ),
    );
    if (result == null || !mounted) return;

    final values = (result['values'] as List).cast<Map<String, dynamic>>();
    final note = (result['note'] as String?)?.trim();

    setState(() => _busy = true);
    try {
      await ref.read(inspectionRepositoryProvider).saveMeasurements(
            widget.requestId,
            values,
            note: note == null || note.isEmpty ? null : note,
          );
      ref.invalidate(requestInspectionProvider(widget.requestId));
      if (mounted) {
        showOmranToast(context, 'وصلتنا مقاساتك، والشركة هتسعّر على أساسها.');
      }
    } catch (_) {
      if (mounted) showOmranToast(context, 'مش قادرين نحفظ المقاسات دلوقتي.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// «٣٠ ديسمبر ٢٠٢٦، ١٠:٠٠ ص» — التاريخ والوقت قطعة واحدة مابتتقسمش.
  ///
  /// المسافات كلها غير قابلة للكسر، فالسطر مابيقفش بين اليوم والشهر ولا
  /// بين الوقت و«ص/م» — مفيش حرف بيفضل لوحده في سطر.
  String _whenLabel(String? day, String? clock) {
    String solid(String v) => v.replaceAll(' ', '\u00A0');
    final date = day == null ? '' : solid(_dayLabel(day));
    final time = clock == null || clock.trim().isEmpty
        ? ''
        : solid(formatTimeAr('${day ?? '2000-01-01'}T${clock.trim()}'));
    if (time.isEmpty) return date;
    return date.isEmpty ? time : '$date،\u00A0$time';
  }

  String _dayLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'غير محدد';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return toArabicDigits(
      '${parsed.day} ${_monthName(parsed.month)} ${parsed.year}',
    );
  }

  static String _monthName(int m) => const [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ][(m - 1).clamp(0, 11)];
}

class _InspectionDraft {
  const _InspectionDraft(this.date, this.address, this.note, {this.time});

  final DateTime date;
  final String address;
  final String? note;
  final TimeOfDay? time;
}

class _InspectionSheet extends StatefulWidget {
  const _InspectionSheet({required this.initialAddress});

  final String initialAddress;

  @override
  State<_InspectionSheet> createState() => _InspectionSheetState();
}

class _InspectionSheetState extends State<_InspectionSheet> {
  late final TextEditingController _address =
      TextEditingController(text: widget.initialAddress);
  final TextEditingController _note = TextEditingController();
  late DateTime _date = _days().first;
  bool _customDay = false;
  DateTime? _customDate;
  TimeOfDay _customTime = const TimeOfDay(hour: 10, minute: 0);

  static List<DateTime> _days() {
    final today = DateTime.now();
    final out = <DateTime>[];
    var cursor = DateTime(today.year, today.month, today.day + 1);
    while (out.length < 10) {
      if (cursor.weekday != DateTime.friday) out.add(cursor);
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }
    return out;
  }

  @override
  void dispose() {
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _customDate ?? _date,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year, today.month, today.day + 90),
    );
    if (picked != null && mounted) setState(() => _customDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _customTime);
    if (picked != null && mounted) setState(() => _customTime = picked);
  }

  String get _timeLabel {
    final h = _customTime.hourOfPeriod == 0 ? 12 : _customTime.hourOfPeriod;
    final m = _customTime.minute.toString().padLeft(2, '0');
    final suffix = _customTime.period == DayPeriod.am ? 'ص' : 'م';
    return toArabicDigits('$h:$m $suffix');
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final days = _days();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      // المحتوى بيتزحلق لما الكيبورد يفتح، بدل ما الـColumn يتكسر.
      // من غير كيبورد الارتفاع طبيعي زي ما هو، فالشكل في وضع الراحة مايتغيّرش.
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.screenPadding,
          AppSpace.screenPadding,
          AppSpace.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('احجز معاينة',
                style: text.sectionTitle.copyWith(color: AppColors.heading)),
            const SizedBox(height: AppSpace.s8),
            Text('اختار اليوم اللي يناسبك، واكتب عنوان المعاينة.',
                style: text.caption.copyWith(color: AppColors.muted)),
            const SizedBox(height: AppSpace.s16),
            SizedBox(
              height: AppSize.dayChipRow,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: days.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s8),
                itemBuilder: (context, i) {
                  if (i == 0) return _customChip(text);
                  final day = days[i - 1];
                  final selected = !_customDay && day == _date;
                  return InkWell(
                    onTap: () => setState(() {
                      _customDay = false;
                      _date = day;
                    }),
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: Container(
                      width: AppSize.dayChip,
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.accentGold : AppColors.paperAlt,
                        borderRadius: BorderRadius.circular(AppRadius.tile),
                        border: Border.all(
                          color: selected
                              ? AppColors.accentGold
                              : AppColors.inputBorder,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            toArabicDigits('${day.day}'),
                            style: text.body.copyWith(
                              color: selected ? AppColors.white : AppColors.heading,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _InspectionCardState._monthName(day.month),
                            style: text.caption.copyWith(
                              color: selected ? AppColors.white : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_customDay) ...[
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _pickField(
                      label: 'التاريخ',
                      value: _customDate == null
                          ? 'اختار التاريخ'
                          : toArabicDigits(
                              '${_customDate!.day} ${_InspectionCardState._monthName(_customDate!.month)}',
                            ),
                      onTap: _pickDate,
                      active: _customDate != null,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s10),
                  Expanded(
                    child: _pickField(
                      label: 'الوقت',
                      value: _timeLabel,
                      onTap: _pickTime,
                      active: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s6),
              Text(
                'لو الميعاد مش من المتاح، اكتب اللي يناسبك وهنأكده معاك.',
                style: text.caption.copyWith(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: AppSpace.s16),
            TextField(
              controller: _address,
              maxLines: 2,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                labelText: 'عنوان المعاينة',
                hintText: 'المدينة، الشارع، رقم العمارة، الدور',
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            TextField(
              controller: _note,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة (اختياري)',
                hintText: 'مثال: بعد العصر، أو فيلا ورا مسجد',
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            _InspectionCta(
              label: 'أكد المعاينة',
              icon: Icons.check_rounded,
              onPressed: () {
                final address = _address.text.trim();
                if (_customDay && _customDate == null) {
                  showOmranToast(context, 'اختار التاريخ الأول.');
                  return;
                }
                if (address.isEmpty) {
                  showOmranToast(context, 'اكتب عنوان المعاينة الأول.');
                  return;
                }
                Navigator.of(context).pop(
                  _InspectionDraft(
                    _customDay ? _customDate! : _date,
                    address,
                    _note.text.trim().isEmpty ? null : _note.text.trim(),
                    time: _customDay ? _customTime : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _customChip(AppText text) {
    return InkWell(
      onTap: () => setState(() => _customDay = true),
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: Container(
        width: AppSize.dayChip,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
        decoration: BoxDecoration(
          color: _customDay ? AppColors.accentGold : AppColors.paper,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(color: AppColors.accentGold),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add,
              size: AppIconSize.base,
              color: _customDay ? AppColors.white : AppColors.accentGold,
            ),
            Text(
              'ميعاد تاني',
              style: text.caption.copyWith(
                color: _customDay ? AppColors.white : AppColors.accentGold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickField({
    required String label,
    required String value,
    required VoidCallback onTap,
    required bool active,
  }) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.caption.copyWith(color: AppColors.muted)),
        const SizedBox(height: AppSpace.s6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(
                color: active ? AppColors.accentGold : AppColors.inputBorder,
                width: active ? 1.6 : 1,
              ),
            ),
            child: Text(
              value,
              style: text.body.copyWith(color: AppColors.heading),
            ),
          ),
        ),
      ],
    );
  }
}

class _MeasurementsSheet extends ConsumerStatefulWidget {
  const _MeasurementsSheet({required this.rows, required this.requestId});

  final List<Map<String, dynamic>> rows;
  final String requestId;

  @override
  ConsumerState<_MeasurementsSheet> createState() => _MeasurementsSheetState();
}

class _MeasureRow {
  _MeasureRow({
    required this.key,
    required this.label,
    required this.controller,
    this.added = false,
  });

  final String key;
  final String label;
  final TextEditingController controller;
  final bool added;
}

class _MeasurementsSheetState extends ConsumerState<_MeasurementsSheet> {
  late final List<_MeasureRow> _rows = [
    for (var i = 0; i < widget.rows.length; i++)
      _MeasureRow(
        key: (widget.rows[i]['field_key'] as String?) ?? 'm${i + 1}',
        label: _label(widget.rows[i]['label_ar']),
        controller: TextEditingController(
          text: _num(widget.rows[i]['value_cm']),
        ),
      ),
  ];
  final TextEditingController _note = TextEditingController();

  static String _label(Object? raw) {
    final value = (raw as String?)?.trim();
    if (value == null || value.isEmpty) return 'مقاس';
    return value
        .replaceAll('الحائط', 'الجدار')
        .replaceAll('حوائط', 'جدران')
        .replaceAll('حيطة', 'جدار');
  }

  static String _num(Object? raw) {
    if (raw == null) return '';
    final v = raw is num ? raw : num.tryParse(raw.toString());
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.controller.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  void _addWall() {
    final walls = _rows.where((r) => r.label.startsWith('جدار')).length;
    setState(() {
      _rows.add(_MeasureRow(
        key: 'custom_wall_${_rows.length + 1}',
        label: 'جدار ${toArabicDigits('${walls + 1}')}',
        controller: TextEditingController(),
        added: true,
      ));
    });
  }

  void _removeRow(_MeasureRow row) {
    setState(() => _rows.remove(row));
    row.controller.dispose();
  }

  void _save() {
    final values = <Map<String, dynamic>>[];
    for (final row in _rows) {
      final raw = row.controller.text.trim();
      if (raw.isEmpty) continue;
      values.add({
        'field_key': row.key,
        'label_ar': row.label,
        'value_cm': raw,
      });
    }
    if (values.isEmpty) {
      showOmranToast(context, 'اكتب مقاس واحد على الأقل.');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'values': values,
      'note': _note.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheetTop),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.screenPadding,
          AppSpace.screenPadding,
          AppSpace.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: AppSize.sheetHeadTile,
                  height: AppSize.sheetHeadTile,
                  decoration: BoxDecoration(
                    color: AppColors.stepTint,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: const Icon(Icons.straighten,
                      size: AppSize.sheetHeadGlyph, color: AppColors.brass),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text(
                    'مقاساتك الحقيقية',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: text.sectionTitle.copyWith(color: AppColors.heading),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              'اكتب المقاسات بالسنتيمتر. ولو المقاسات واضحة مش هنحتاج معاينة.',
              style: text.caption.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpace.s16),
            Text('الجدران',
                style: text.caption.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: AppSpace.s8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _rows.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.dividerSoft,
                        indent: AppSpace.s14,
                        endIndent: AppSpace.s14,
                      ),
                    _rowTile(_rows[i], text),
                  ],
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.dividerSoft,
                    indent: AppSpace.s14,
                    endIndent: AppSpace.s14,
                  ),
                  InkWell(
                    onTap: _addWall,
                    child: SizedBox(
                      height: AppSize.addWallRow,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add,
                              size: AppIconSize.addWall,
                              color: AppColors.brass),
                          const SizedBox(width: AppSpace.s6),
                          Text(
                            'ضيف جدار',
                            style: text.body.copyWith(
                              color: AppColors.brass,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            SpacePhotosBlock(requestId: widget.requestId),
            const SizedBox(height: AppSpace.s16),
            Text('ملاحظات',
                style: text.caption.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: AppSpace.s8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.inputBorder),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s14,
                vertical: AppSpace.s6,
              ),
              child: TextField(
                controller: _note,
                maxLines: 3,
                minLines: 2,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: text.body.copyWith(color: AppColors.heading),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText:
                      'أي تفاصيل تفيدنا: فين الباب، فين الشباك، حاجة مش متأكد منها.',
                  hintStyle: text.caption.copyWith(color: AppColors.faint),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            _InspectionCta(
              label: 'احفظ المقاسات',
              icon: Icons.check_rounded,
              onPressed: _save,
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _rowTile(_MeasureRow row, AppText text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s14,
        vertical: AppSpace.s11,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: text.body.copyWith(
                color: AppColors.heading,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Container(
            width: AppSize.measureFieldWidth,
            height: AppSize.measureFieldHeight,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.row),
              border: Border.all(color: AppColors.inputBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: row.controller,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: text.body.copyWith(
                      color: AppColors.heading,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                Text('سم', style: text.caption.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
          SizedBox(
            width: AppSpace.s32,
            child: row.added
                ? InkWell(
                    onTap: () => _removeRow(row),
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpace.s6),
                      child: Icon(Icons.close,
                          size: AppIconSize.fieldClose,
                          color: AppColors.faint),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _InspectionStep extends StatelessWidget {
  const _InspectionStep({required this.index, required this.label});

  final int index;
  final String label;

  static const List<String> _numerals = [
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
    '١٠',
  ];

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: text.body.copyWith(color: AppColors.body),
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Container(
          width: AppSize.stepNode,
          height: AppSize.stepNode,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.stepTint,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.brass.withValues(alpha: 0.55)),
          ),
          child: Text(
            _numerals[(index - 1).clamp(0, _numerals.length - 1)],
            style: text.caption.copyWith(
              color: AppColors.labelSection,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InspectionCta extends StatelessWidget {
  const _InspectionCta({
    required this.label,
    required this.icon,
    this.onPressed,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return SizedBox(
      width: double.infinity,
      height: AppSize.cta,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: enabled ? null : AppColors.chip,
          gradient: enabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.ctaTop, AppColors.ctaBottom],
                )
              : null,
          borderRadius: BorderRadius.circular(AppRadius.button),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.button),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.button),
            onTap: enabled ? onPressed : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(AppColors.onPrimary),
                    ),
                  )
                else
                  Text(
                    label,
                    style: AppText.of(context).button.copyWith(
                          color: AppColors.onPrimary,
                          fontSize: AppFont.ctaLabel,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                PositionedDirectional(
                  start: AppSpace.s20,
                  child: Icon(icon, size: AppIconSize.lg, color: AppColors.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InspectionSecondaryCta extends StatelessWidget {
  const _InspectionSecondaryCta({
    required this.label,
    this.onPressed,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;

  /// true: زر بعرض البطاقة (زر تاني تحت الـCTA الأساسي).
  /// false: زر بعرض الكلام بس، وبيتساب على أول السطر جوه الـWrap.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.cta,
      width: expand ? double.infinity : null,
      child: Material(
        color: AppColors.ctaSoft,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.ctaBorder),
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                style: AppText.of(context).button.copyWith(
                      color: AppColors.accent,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر بيوضّح إن الميعاد قرب والشركة هي اللي بتعيد جدولته.
class _LockedNote extends StatelessWidget {
  const _LockedNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'الميعاد قرب (أقل من ٢٤ ساعة) — كلّمنا في المحادثة والشركة هتعيد الجدولة.',
      style: AppText.of(context).caption.copyWith(color: AppColors.muted),
    );
  }
}
