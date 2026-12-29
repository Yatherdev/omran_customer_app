/// ورقة «شارك طلبك»: الطلب زي ما العميل كتبه — أوضة أوضة، بمقاساتها
/// وملاحظاتها وصورها. مفيش سعر، ومفيش أي بيانات داخلية (ورشة، تكلفة، رقم
/// داخلي).
///
/// الملف ده منطق صافي (من غير واجهة): بياخد صفوف `request_rooms` و
/// `request_field_values` والصور، ويرجّع شكل الورقة. الشاشة بترسمه،
/// والاختبارات بتقراه من غير ما تفتح شاشة.
library;

import '../core/formatters.dart';
import '../l10n/app_localizations.dart';
import 'models.dart';

/// مصدر المقاس زي ما العميل شافه.
String shareSourceLabel(String? source) => switch (source) {
      'measured' => 'مقيس',
      'estimated' => 'تقديري',
      _ => 'مش معروف',
    };

/// جاهزية المكان بالكلام — نفس الاختيارات الأربعة اللي في شاشة المكان.
String sharePlaceReadyLabel(String? value) => switch (value) {
      'ready' => 'جاهز للقياس',
      'finishing' => 'لسه بيتشطب',
      'under_construction' => 'تحت الإنشاء',
      'design_only' => 'تصميم بس',
      _ => '',
    };

/// نفس الحالات الأربعة بالإنجليزي. العربي بيفضل زي ما هو في
/// `sharePlaceReadyLabel` حرف بحرف.
String sharePlaceReadyLabelEn(AppLocalizations l10n, String? value) =>
    switch (value) {
      'ready' => l10n.sharePlaceReady,
      'finishing' => l10n.sharePlaceFinishing,
      'under_construction' => l10n.sharePlaceUnderConstruction,
      'design_only' => l10n.sharePlaceDesignOnly,
      _ => '',
    };

/// مقاس واحد في أوضة.
class ShareField {
  const ShareField({
    required this.label,
    this.valueCm,
    required this.source,
  });

  final String label;
  final double? valueCm;
  final String source;

  bool get hasValue => valueCm != null;

  /// «٣٠٠ سم · مقيس» — نفس شكل السطر في الورقة.
  String get valueLabel => hasValue
      ? '${_num(valueCm!)} سم · ${shareSourceLabel(source)}'
      : '— · ${shareSourceLabel(source)}';

  static String _num(double v) {
    final rounded = v.roundToDouble();
    if ((v - rounded).abs() < 0.01) return rounded.toInt().toString();
    return v.toString();
  }
}

/// صورة واحدة في الورقة. [note] ملاحظة الصورة لو العميل كتبها.
class SharePhoto {
  const SharePhoto({required this.storagePath, this.note});

  final String storagePath;
  final String? note;
}

/// أوضة واحدة: اسمها، ملاحظاتها، مقاساتها، صورها، وجاهزية مكانها.
class ShareRoom {
  const ShareRoom({
    required this.name,
    required this.notes,
    required this.fields,
    required this.photos,
    this.placeReady = '',
    this.placeReadyCode = '',
    this.style = '',
    this.needs = const <String>[],
    this.doors = '',
    this.storage = const <String>[],
    this.appliances = const <String>[],
    this.chairs = 0,
    this.level = '',
  });

  final String name;
  final String notes;
  final List<ShareField> fields;
  final List<SharePhoto> photos;
  final String placeReady;

  /// نفس الحالة بالكود المخزّن (ready · finishing · under_construction ·
  /// design_only) — الورقة الإنجليزية بتقرا منه.
  final String placeReadyCode;

  /// باقي إجابات العميل على الأوضة — نصوص مخزّنة زي ما هي، والترجمة بتاعة
  /// العرض بتحصل في الخرايط اللي بره.
  final String style;
  final List<String> needs;
  final String doors;
  final List<String> storage;
  final List<String> appliances;
  final int chairs;
  final String level;

  bool get hasAnswers =>
      style.trim().isNotEmpty ||
      needs.isNotEmpty ||
      doors.trim().isNotEmpty ||
      storage.isNotEmpty ||
      appliances.isNotEmpty ||
      chairs > 0 ||
      level.trim().isNotEmpty;

  bool get hasContent =>
      fields.isNotEmpty ||
      notes.trim().isNotEmpty ||
      photos.isNotEmpty ||
      hasAnswers;
}

/// الورقة كاملة.
class ShareSheet {
  const ShareSheet({
    required this.orderNumber,
    required this.section,
    required this.rooms,
    this.priorities = const <String>[],
    this.budgetBand = '',
    this.budgetMin,
    this.budgetMax,
    this.customerName = '',
    this.customerPhone = '',
  });

  final String orderNumber;

  /// اسم القسم على الطلب — بيتعرض في سطر «القسم».
  final String section;

  final List<ShareRoom> rooms;

  /// أسئلة الطلب كله: الأولويات والميزانية واللي كتبه العميل بنفسه.
  final List<String> priorities;
  final String budgetBand;
  final int? budgetMin;
  final int? budgetMax;
  final String customerName;
  final String customerPhone;

  int get fieldCount =>
      rooms.fold<int>(0, (sum, room) => sum + room.fields.length);

  int get photoCount =>
      rooms.fold<int>(0, (sum, room) => sum + room.photos.length);

  /// أول صورة في الورقة (للمعاينة في الشاشة).
  SharePhoto? get firstPhoto {
    for (final room in rooms) {
      if (room.photos.isNotEmpty) return room.photos.first;
    }
    return null;
  }
}

/// بيبني الورقة من البيانات الحقيقية.
///
/// - [roomRows]: صفوف `request_rooms` (id, sort, notes_ar, place_ready,
///   categories.name_ar) — المصدر الأساسي لاسم الأوضة وملاحظاتها.
/// - [fieldRows]: صفوف `request_field_values` (room_id, label_ar, value_cm,
///   source, sort) — المقاسات، ومربوطة بالأوضة عن طريق room_id.
/// - [photos]: صور الطلب، مربوطة بالأوضة بـ room_index.
/// - [requestPayload]: `requests` — بيستخدم احتياطي بس: للطلبات اللي اتكتبت
///   قبل ما `request_rooms` تبقى مصدر الأوض، ولاسم القسم.
///
/// مفيش أي استثناء هنا: أي حاجة ناقصة بتطلع أوضة فاضية أو سطر «—»، مش شاشة
/// واقفة.
ShareSheet buildShareSheet({
  required String requestId,
  required String orderNumber,
  required List<Map<String, dynamic>> roomRows,
  required List<Map<String, dynamic>> fieldRows,
  required List<RequestPhoto> photos,
  Map<String, dynamic>? requestPayload,
  /// اسم أوضة لسه من غير اسم، واسم الطلب اللي مفيش فيه أوض — باللغة اللي
  /// بيتعرض بيها. الافتراضي هو النص العربي القديم بالظبط.
  String Function(int index)? roomNameFallback,
  String requestNameFallback = 'طلبك',
}) {
  final roomFallback = roomNameFallback ?? (int i) => 'أوضة ${i + 1}';
  final payloadRooms = _payloadRooms(requestPayload);
  final section = _sectionName(requestPayload);

  // الصور: مش بنعرض صور الخبير (دي بتتبعت للعميل مش منه).
  final visiblePhotos = <RequestPhoto>[
    for (final p in photos)
      if (p.kind != 'expert_request') p,
  ];

  final rooms = <ShareRoom>[];

  final rows = <Map<String, dynamic>>[...roomRows]
    ..sort((a, b) => _int(a['sort']).compareTo(_int(b['sort'])));

  if (rows.isNotEmpty) {
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final rowId = row['id'] as String?;
      final payload = i < payloadRooms.length ? payloadRooms[i] : null;
      final name = _firstNonEmpty(<Object?>[
        _categoryName(row),
        payload?['name_ar'],
        roomFallback(i),
      ]);
      final notes = _firstNonEmpty(<Object?>[
        row['notes_ar'],
        payload?['notes'],
      ]);
      final ready = _firstNonEmpty(<Object?>[
        row['place_ready'],
        payload?['place_ready'],
      ]);
      final answers = _answersOf(payload, requestPayload?['level']);
      rooms.add(
        ShareRoom(
          name: name,
          notes: notes,
          placeReady: sharePlaceReadyLabel(ready),
          placeReadyCode: ready,
          style: answers['style']! as String,
          needs: answers['needs']! as List<String>,
          doors: answers['doors']! as String,
          storage: answers['storage']! as List<String>,
          appliances: answers['appliances']! as List<String>,
          chairs: answers['chairs']! as int,
          level: answers['level']! as String,
          fields: _fieldsFor(
            fieldRows: fieldRows,
            roomId: rowId,
            payload: payload,
            roomIndex: i,
          ),
          photos: _photosFor(visiblePhotos, i),
        ),
      );
    }
  } else if (payloadRooms.isNotEmpty) {
    // طلب قديم: الأوض في حمولة الطلب بس، ومفيش صفوف request_rooms.
    for (var i = 0; i < payloadRooms.length; i++) {
      final room = payloadRooms[i];
      rooms.add(
        ShareRoom(
          name: _firstNonEmpty(<Object?>[room['name_ar'], roomFallback(i)]),
          notes: _firstNonEmpty(<Object?>[room['notes']]),
          placeReady: sharePlaceReadyLabel(
            _firstNonEmpty(<Object?>[room['place_ready']]),
          ),
          placeReadyCode: _firstNonEmpty(<Object?>[room['place_ready']]),
          fields: _fieldsFor(
            fieldRows: fieldRows,
            roomId: null,
            payload: room,
            roomIndex: i,
          ),
          photos: _photosFor(visiblePhotos, i),
        ),
      );
    }
  } else {
    // مفيش أوض خالص: سطر واحد باسم القسم، ومقاسات على مستوى الطلب.
    final answers = _answersOf(null, requestPayload?['level']);
    rooms.add(
      ShareRoom(
        style: answers['style']! as String,
        needs: <String>[
          ...answers['needs']! as List<String>,
          if (requestPayload?['needs'] is List)
            for (final n in requestPayload!['needs'] as List)
              if (n is String && n.trim().isNotEmpty) n.trim(),
        ],
        level: answers['level']! as String,
        name: section.isEmpty ? requestNameFallback : section,
        notes: _firstNonEmpty(<Object?>[requestPayload?['notes']]),
        placeReady: sharePlaceReadyLabel(
          _firstNonEmpty(<Object?>[requestPayload?['place_ready']]),
        ),
        placeReadyCode: _firstNonEmpty(<Object?>[requestPayload?['place_ready']]),
        fields: _fieldsFor(
          fieldRows: fieldRows,
          roomId: null,
          payload: null,
          roomIndex: 0,
        ),
        photos: _photosFor(visiblePhotos, 0),
      ),
    );
  }

  final priorities = requestPayload?['priorities'];
  final min = requestPayload?['budget_min'];
  final max = requestPayload?['budget_max'];
  return ShareSheet(
    orderNumber: orderNumber.isEmpty ? orderRef(requestId) : orderNumber,
    section: section,
    rooms: rooms,
    priorities: <String>[
      if (priorities is List)
        for (final p in priorities)
          if (p is String && p.trim().isNotEmpty) p,
    ],
    budgetBand: (requestPayload?['budget_band'] as String?) ?? '',
    budgetMin: min is num ? min.toInt() : null,
    budgetMax: max is num ? max.toInt() : null,
    customerName: (requestPayload?['customer_name'] as String?) ?? '',
    customerPhone: (requestPayload?['customer_phone'] as String?) ?? '',
  );
}

/// مقاسات أوضة واحدة: صفوفها في `request_field_values` (room_id)، ولو مفيش
/// (طلب قديم) بنقرا من حمولة الأوضة في `requests.rooms`.
List<ShareField> _fieldsFor({
  required List<Map<String, dynamic>> fieldRows,
  required String? roomId,
  required Map<String, dynamic>? payload,
  required int roomIndex,
}) {
  final rows = <Map<String, dynamic>>[];
  if (roomId != null) {
    for (final row in fieldRows) {
      if (row['room_id'] == roomId) rows.add(row);
    }
  }
  // احتياطي الطلبات القديمة: مفيش room_id على المقاسات.
  if (rows.isEmpty && roomId == null && roomIndex == 0) {
    for (final row in fieldRows) {
      if (row['room_id'] == null) rows.add(row);
    }
  }
  rows.sort((a, b) => _int(a['sort']).compareTo(_int(b['sort'])));

  final out = <ShareField>[
    for (final row in rows)
      ShareField(
        label: _firstNonEmpty(<Object?>[row['label_ar'], row['field_key']]),
        valueCm: _double(row['value_cm']),
        source: (row['source'] as String?) ?? 'unknown',
      ),
  ];

  // حمولة الأوضة فيها نفس المقاسات بشكل map — بتستخدم لو الصفوف مش موجودة.
  if (out.isEmpty && payload != null) {
    final fields = payload['fields'];
    if (fields is Map) {
      for (final entry in fields.entries) {
        final value = entry.value;
        if (value is! Map) continue;
        out.add(
          ShareField(
            label: _firstNonEmpty(<Object?>[value['label'], entry.key]),
            valueCm: _double(value['value_cm']),
            source: (value['source'] as String?) ?? 'unknown',
          ),
        );
      }
    }
  }
  return out;
}

List<SharePhoto> _photosFor(List<RequestPhoto> photos, int roomIndex) => <SharePhoto>[
      for (final p in photos)
        if (p.roomIndex == roomIndex)
          SharePhoto(
            storagePath: p.storagePath,
            note: (p.note ?? '').trim().isEmpty ? null : p.note!.trim(),
          ),
    ];

/// إجابات العميل على الأوضة: الطراز، المهم بالنسباله، الأبواب، تخزين وأجهزة
/// المطبخ، وعدد الكراسي — من حمولة الأوضة زي ما اتحفظت.
Map<String, Object> _answersOf(
  Map<String, dynamic>? payloadRoom,
  Object? requestLevel,
) {
  List<String> list(Object? v) => <String>[
        if (v is List)
          for (final e in v)
            if (e is String && e.trim().isNotEmpty) e.trim(),
      ];
  String text(Object? v) => v is String ? v.trim() : '';

  final kitchen = payloadRoom?['kitchen'];
  final chairs = payloadRoom?['chairs'];
  return <String, Object>{
    'style': text(payloadRoom?['style']),
    'needs': list(payloadRoom?['needs']),
    'doors': text(payloadRoom?['doors']),
    'storage': kitchen is Map ? list(kitchen['storage']) : const <String>[],
    'appliances': kitchen is Map ? list(kitchen['appliances']) : const <String>[],
    'chairs': chairs is num ? chairs.toInt() : 0,
    'level': text(payloadRoom?['level']).isEmpty
        ? text(requestLevel)
        : text(payloadRoom?['level']),
  };
}

List<Map<String, dynamic>> _payloadRooms(Map<String, dynamic>? request) {
  final raw = request?['rooms'];
  if (raw is! List) return const <Map<String, dynamic>>[];
  return <Map<String, dynamic>>[
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

String _sectionName(Map<String, dynamic>? request) {
  final c = request?['categories'];
  if (c is Map) {
    final name = c['name_ar'];
    if (name is String && name.trim().isNotEmpty) return name.trim();
  }
  // section_name_ar مش عمود في requests — الاسم بييجي من categories.name_ar
  // اللي متسجل مع الطلب. مفيش احتياطي تاني.
  return '';
}

String _categoryName(Map<String, dynamic> row) {
  final c = row['categories'];
  if (c is Map) {
    final name = c['name_ar'];
    if (name is String) return name.trim();
  }
  return '';
}

String _firstNonEmpty(List<Object?> values) {
  for (final v in values) {
    if (v is String && v.trim().isNotEmpty) return v.trim();
  }
  return '';
}

int _int(Object? v) => v is num ? v.toInt() : 0;

double? _double(Object? v) => v is num ? v.toDouble() : null;
