part of 'request_overview.dart';


// -----------------------------------------------------------------------------
// شيت الأوض
// -----------------------------------------------------------------------------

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
  int get _fieldCount {
    if (widget.rooms.isEmpty) return _singleSpecs.length;
    return widget.rooms.length * _roomSpecs(const <String, dynamic>{}).length;
  }

  int get _roomCount => widget.rooms.isEmpty ? 1 : widget.rooms.length;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final isSingle = widget.rooms.isEmpty;
    final activeSpecs = isSingle
        ? _singleSpecs
        : _roomSpecs(widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]);
    final activeName = isSingle
        ? (widget.singleRoomName ?? '')
        : ((widget.rooms[_tab.clamp(0, widget.rooms.length - 1)]['name_ar']
                  as String?) ??
              'أوضة ${arDigits(_tab + 1)}');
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
            color: _cSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              _SheetHandle(),
              _SheetHeader(
                title: isSingle ? 'تفاصيل الأوضة' : 'تفاصيل الأوض',
                subtitle: isSingle
                    ? 'أوضة واحدة · ${arDigits(_singleSpecs.length)} حقول'
                    : '${arDigits(_roomCount)} أوض · ${arDigits(_fieldCount)} حقل',
                onClose: () => Navigator.of(context).pop(),
              ),
              if (_multi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: _roomsSubGap),
                  child: _RoomsStrip(
                    rooms: <String>[
                      for (var i = 0; i < widget.rooms.length; i++)
                        (widget.rooms[i]['name_ar'] as String?) ??
                            'أوضة ${arDigits(i + 1)}',
                    ],
                    selected: _tab,
                    onSelected: (i) => setState(() => _tab = i),
                  ),
                ),
                const SizedBox(height: _roomsStripBottomGap),
              ] else
                const SizedBox(height: _roomsSubGap),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _cCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _cSoftLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'أوضة ${_twoDigits(_tab + 1)}',
                      style: TextStyle(
                        fontSize: _s(context, 2.4, 8.5, 10),
                        fontWeight: FontWeight.w700,
                        color: _cOrange,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      activeName,
                      style: TextStyle(
                        fontSize: _s(context, 4.9, 15, 20),
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: _cInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _FieldsGrid(rows: activeSpecs),
                    if (activeNotes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _SheetNote(text: activeNotes),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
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
  List<_Spec> _roomSpecs(Map<String, dynamic> room) {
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
          if (cm is num) parts.add('$label: ${arDigits(cm)} سم');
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
      _Spec('المقاسات', fields()),
      _Spec('الطراز', str(room['style'])),
      _Spec('مستوى الخامات', _levelLabels[room['level']] ?? ''),
      _Spec('المهم بالنسبالك', needs()),
      _Spec('فتح الأبواب', str(room['doors'])),
      _Spec('التخزين', kitchenList('storage')),
      _Spec('الأجهزة الكهربائية', kitchenList('appliances')),
      _Spec('عدد الكراسي', chairs is num && chairs > 0 ? arDigits(chairs) : ''),
    ];
  }

  List<_Spec> get _singleSpecs {
    String fields() {
      if (widget.fieldRows.isEmpty) return '';
      final parts = <String>[];
      for (final row in widget.fieldRows) {
        final label = row['label_ar'] ?? row['field_key'] ?? '';
        final cm = row['value_cm'];
        parts.add('$label: ${cm is num ? arDigits(cm) : '—'} سم');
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
      _Spec('المكان', switch (placeReady) {
        'ready' => 'جاهز للتصنيع',
        'finishing' => 'لسه تحت التشطيب',
        'under_construction' => 'تحت الإنشاء',
        'design_only' => 'تصميم بس',
        _ => '',
      }),
      _Spec('المقاسات', fields()),
      _Spec('الخامات', _levelLabels[widget.request['level']] ?? ''),
      _Spec('الاحتياجات', needs()),
    ];
  }

  String _twoDigits(int value) =>
      value < 10 ? '٠${arDigits(value)}' : arDigits(value);
}