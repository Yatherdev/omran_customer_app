part of 'request_overview.dart';



class _Spec {
  const _Spec(this.label, this.value);

  final String label;
  final String value;
}

class _RoomsSheet extends StatefulWidget {
  const _RoomsSheet({
    required this.request,
    required this.rooms,
    required this.singleRoomName,
    required this.photos,
    required this.urls,
    required this.fieldRows,
  });

  final Map<String, dynamic> request;
  final List<Map<String, dynamic>> rooms;
  final String? singleRoomName;
  final List<RequestPhoto> photos;
  final Map<String, String> urls;
  final List<Map<String, dynamic>> fieldRows;

  @override
  State<_RoomsSheet> createState() => _RoomsSheetState();
}

class _RoomsSheetState extends State<_RoomsSheet> {
  int _tab = 0;

  bool get _multi => widget.rooms.length > 1;

  /// عدد الصفوف المعروضة في الشيت (ثابت لكل أوضة).
  int _fieldCount(AppLocalizations l10n, AppFormats formats) {
    // عدد الحقول اللي ليها قيمة فعلية، مش عدد صفوف المواصفات المعروضة.
    if (widget.rooms.isEmpty) return _filledCount(_singleSpecs(l10n, formats));
    var total = 0;
    for (final r in widget.rooms) {
      total += _filledCount(_roomSpecs(r, l10n, formats));
    }
    return total;
  }

  static int _filledCount(List<_Spec> specs) =>
      specs.where((s) => s.value.trim().isNotEmpty).length;

  int get _roomCount => widget.rooms.isEmpty ? 1 : widget.rooms.length;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formats = AppFormats.of(l10n.localeName);
    final height = MediaQuery.sizeOf(context).height;
    final isSingle = widget.rooms.isEmpty;
    final activeSpecs = isSingle
        ? _singleSpecs(l10n, formats)
        : _roomSpecs(widget.rooms[_tab.clamp(0, widget.rooms.length - 1)],
            l10n, formats);
    final activeName = isSingle
        ? (widget.singleRoomName ?? '')
        : ((widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]['name_ar']
                  as String?) ??
              l10n.roomTab(formats.digits(_tab + 1)));
    final activeNotes = isSingle
        ? ((widget.request['notes'] as String?) ?? '').trim()
        : (((widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]['notes']
                      as String?) ??
                  '')
              .trim());

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.ground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              _SheetHandle(),
              _SheetHeader(
                title: isSingle ? l10n.roomDetails : l10n.roomsDetails,
                subtitle: isSingle
                    ? l10n.countOneRoomFields(
                        _filledCount(_singleSpecs(l10n, formats)), formats)
                    : l10n.roomsFieldsCount(formats.digits(_roomCount),
                        formats.digits(_fieldCount(l10n, formats))),
                onClose: () => Navigator.of(context).pop(),
              ),
              if (_multi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: _roomsSubGap),
                  child: _RoomsStrip(
                    rooms: <String>[
                      for (var i = 0; i < widget.rooms.length; i++)
                        (widget.rooms[i]['name_ar'] as String?) ??
                            l10n.roomTab(formats.digits(i + 1)),
                    ],
                    selected: _tab,
                    onSelected: (i) => setState(() => _tab = i),
                  ),
                ),
                const SizedBox(height: _roomsStripBottomGap),
              ] else
                const SizedBox(height: _roomsSubGap),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s14,
                  vertical: AppSpace.s14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.paperAlt,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.roomTab(_twoDigits(_tab + 1, formats)),
                      style: AppText.of(context).caption.copyWith(color: AppColors.orange),
                    ),
                    const SizedBox(height: AppSpace.s3),
                    Text(
                      activeName,
                      style: AppText.of(context).caption.copyWith(color: AppColors.ink),
                    ),
                    const SizedBox(height: AppSpace.s10),
                    _FieldsGrid(rows: activeSpecs),
                    if (activeNotes.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s12),
                      _SheetNote(text: activeNotes),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                child: _SheetCloseButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(height: height * 0.04),
            ],
          ),
        );
      },
    );
  }

  /// مواصفات الأوضة بترتيب ثابت — الفاضي بيظهر «لم يحددها».
  List<_Spec> _roomSpecs(
      Map<String, dynamic> room, AppLocalizations l10n, AppFormats formats) {
    String str(Object? v) {
      final t = v?.toString().trim() ?? '';
      return t;
    }

    String fields() {
      final fields = room['fields'];
      if (fields is! Map || fields.isEmpty) return '';
      final parts = <String>[];
      fields.forEach((key, value) {
        if (value is Map) {
          final label = value['label'] ?? key;
          final cm = value['value_cm'];
          if (cm is num) {
            parts.add(l10n.specFieldCm('$label', formats.digits(cm)));
          }
        }
      });
      return parts.join(' · ');
    }

    String needs() {
      final n = room['needs'];
      if (n is! List || n.isEmpty) return '';
      return n.join(' · ');
    }

    String kitchenList(String key) {
      final k = room['kitchen'];
      if (k is! Map) return '';
      final v = k[key];
      if (v is! List || v.isEmpty) return '';
      return v.join(' · ');
    }

    final chairs = room['chairs'];
    return <_Spec>[
      _Spec(l10n.stepSizes, fields()),
      _Spec(l10n.style, str(room['style'])),
      _Spec(l10n.materialLevel, levelLabelFor(l10n, room['level'])),
      _Spec(l10n.specImportant, needs()),
      _Spec(l10n.specDoors, str(room['doors'])),
      _Spec(l10n.specStorage, kitchenList('storage')),
      _Spec(l10n.appliances, kitchenList('appliances')),
      _Spec(l10n.numberChairs,
          chairs is num && chairs > 0 ? formats.digits(chairs) : ''),
    ];
  }

  List<_Spec> _singleSpecs(AppLocalizations l10n, AppFormats formats) {
    String fields() {
      if (widget.fieldRows.isEmpty) return '';
      final parts = <String>[];
      for (final row in widget.fieldRows) {
        final label = row['label_ar'] ?? row['field_key'] ?? '';
        final cm = row['value_cm'];
        parts.add(l10n.specFieldCm(
            '$label', cm is num ? formats.digits(cm) : '—'));
      }
      return parts.join(' · ');
    }

    String needs() {
      final n = widget.request['needs'];
      if (n is! List || n.isEmpty) return '';
      return n.join(' · ');
    }

    // الجاهزية بقت على الأوضة (request_rooms.place_ready)؛ قيمة الطلب
    // القديمة بتتقرا للطلبات اللي اتكتبت قبل الميجريشن بس.
    final rooms = widget.rooms;
    final roomReady = rooms.isEmpty ? null : rooms.first['place_ready'];
    final placeReady = roomReady is String && roomReady.isNotEmpty
        ? roomReady
        : widget.request['place_ready'];

    return <_Spec>[
      _Spec(l10n.stepPlace, switch (placeReady) {
        'ready' => l10n.placeReady,
        'finishing' => l10n.placeFinishing,
        'under_construction' => l10n.placeUnderConstruction,
        'design_only' => l10n.placeDesignOnly,
        _ => '',
      }),
      _Spec(l10n.stepSizes, fields()),
      _Spec(l10n.specMaterials,
          levelLabelFor(l10n, widget.request['level'])),
      _Spec(l10n.specNeeds, needs()),
    ];
  }

  String _twoDigits(int value, AppFormats formats) => formats.isArabic
      ? (value < 10 ? '٠${arDigits(value)}' : arDigits(value))
      : value.toString().padLeft(2, '0');
}