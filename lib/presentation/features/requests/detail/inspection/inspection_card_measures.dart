part of 'inspection_card.dart';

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
    final walls = _rows.where((r) => r.added).length;
    setState(() {
      _rows.add(_MeasureRow(
        key: 'custom_wall_${_rows.length + 1}',
        label: AppLocalizations.of(context)
            .inspWallLabel(AppFormats.of(AppLocalizations.of(context).localeName)
                .digits(walls + 1)),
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
      showOmranToast(
          context, AppLocalizations.of(context).inspNeedOneMeasure);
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
      textDirection: Directionality.of(context),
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
                    AppLocalizations.of(context).inspYourMeasurements,
                    textAlign: TextAlign.start,
                    style: text.sectionTitle.copyWith(color: AppColors.heading),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              AppLocalizations.of(context).inspMeasurementsBody,
              style: text.caption.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpace.s16),
            Text(AppLocalizations.of(context).inspWalls,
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
                            AppLocalizations.of(context).inspAddWall,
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
            Text(AppLocalizations.of(context).inspNotes,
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
                textAlign: TextAlign.start,
                style: text.body.copyWith(color: AppColors.heading),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: AppLocalizations.of(context).inspNotesHint,
                  hintStyle: text.caption.copyWith(color: AppColors.faint),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            _InspectionCta(
              label: AppLocalizations.of(context).inspSaveMeasurements,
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
                    textAlign: TextAlign.start,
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
                Text(AppLocalizations.of(context).cmUnit,
                    style: text.caption.copyWith(color: AppColors.muted)),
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
