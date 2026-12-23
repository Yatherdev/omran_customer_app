part of 'inspection_card.dart';

/// نتيجة شيت حجز المعاينة: اليوم (+وقت اختياري) والعنوان والملاحظة.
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
