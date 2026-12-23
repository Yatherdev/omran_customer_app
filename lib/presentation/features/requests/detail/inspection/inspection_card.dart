import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_failure.dart';
import '../../../../core/formatters.dart';
import '../../../../core/theme/theme.dart';
import '../../../../data/inspection_repository.dart';
import '../../../../widgets/omran_dialogs.dart';
import 'space_photos_block.dart';

part 'inspection_card_sheet.dart';
part 'inspection_card_measures.dart';
part 'inspection_card_widgets.dart';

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
