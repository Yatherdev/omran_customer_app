// ورقة «شارك طلبك»: الاختبار بيتأكد إن الورقة بتتبني من البيانات الحقيقية —
// الأوض من request_rooms، والمقاسات من request_field_values مربوطة بالأوضة،
// والصور والملاحظات لكل أوضة. الورقة القديمة كانت بتقرا requests.fields
// (عمود مش موجود) فبتطلع فاضية.
//
// شغّله بـ: flutter test test/share/share_sheet_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:omran/data/models.dart';
import 'package:omran/data/share_sheet.dart';

RequestPhoto photo({
  required String id,
  required int roomIndex,
  String kind = 'reference',
  String? note,
}) =>
    RequestPhoto(
      id: id,
      requestId: 'req-1',
      slotKey: null,
      kind: kind,
      storagePath: 'req-1/$id.jpg',
      note: note,
      sort: 0,
      roomIndex: roomIndex,
    );

void main() {
  final roomRows = <Map<String, dynamic>>[
    {
      'id': 'room-a',
      'sort': 0,
      'notes_ar': 'الدولاب على الحيطة الشمال',
      'place_ready': 'ready',
      'categories': {'name_ar': 'دريسنج'},
    },
    {
      'id': 'room-b',
      'sort': 1,
      'notes_ar': null,
      'place_ready': 'finishing',
      'categories': {'name_ar': 'أوضة نوم'},
    },
  ];

  final fieldRows = <Map<String, dynamic>>[
    {
      'room_id': 'room-a',
      'field_key': 'wall_length',
      'label_ar': 'طول الحائط',
      'value_cm': 300,
      'source': 'measured',
      'sort': 0,
    },
    {
      'room_id': 'room-a',
      'field_key': 'ceiling',
      'label_ar': 'ارتفاع السقف',
      'value_cm': 270,
      'source': 'estimated',
      'sort': 1,
    },
    {
      'room_id': 'room-b',
      'field_key': 'room_width',
      'label_ar': 'عرض الغرفة',
      'value_cm': null,
      'source': 'unknown',
      'sort': 0,
    },
  ];

  final photos = <RequestPhoto>[
    photo(id: 'p1', roomIndex: 0, note: 'صورة رقم ١ هي الحيطة'),
    photo(id: 'p2', roomIndex: 0),
    photo(id: 'p3', roomIndex: 1),
    photo(id: 'expert', roomIndex: 0, kind: 'expert_request'),
  ];

  group('الورقة من صفوف الأوض', () {
    final sheet = buildShareSheet(
      requestId: '3f2a91aa-bbcc-ddee-ff00-112233445566',
      orderNumber: 'ORD-1042',
      roomRows: roomRows,
      fieldRows: fieldRows,
      photos: photos,
      requestPayload: {
        'categories': {'name_ar': 'فرش أثاث كامل'},
        'notes': 'ملاحظة على الطلب كله',
      },
    );

    test('سطر لكل أوضة، بالاسم والترتيب', () {
      expect(sheet.rooms.length, 2);
      expect(sheet.rooms[0].name, 'دريسنج');
      expect(sheet.rooms[1].name, 'أوضة نوم');
      expect(sheet.section, 'فرش أثاث كامل');
      expect(sheet.orderNumber, 'ORD-1042');
    });

    test('مقاسات كل أوضة من صفوفها هي بس', () {
      expect(sheet.rooms[0].fields.length, 2);
      expect(sheet.rooms[0].fields.first.label, 'طول الحائط');
      expect(sheet.rooms[0].fields.first.valueLabel, '300 سم · مقيس');
      expect(sheet.rooms[1].fields.length, 1);
      // مقاس من غير رقم بيظهر «—» مع مصدره، مش صفر.
      expect(sheet.rooms[1].fields.first.valueLabel, '— · مش معروف');
    });

    test('ملاحظات كل أوضة على أوضتها', () {
      expect(sheet.rooms[0].notes, 'الدولاب على الحيطة الشمال');
      expect(sheet.rooms[1].notes, '');
    });

    test('جاهزية المكان لكل أوضة لوحدها', () {
      expect(sheet.rooms[0].placeReady, 'جاهز للقياس');
      expect(sheet.rooms[1].placeReady, 'لسه بيتشطب');
    });

    test('الصور على أوضتها، وصور الخبير مش في الورقة', () {
      expect(sheet.rooms[0].photos.length, 2);
      expect(sheet.rooms[1].photos.length, 1);
      expect(sheet.photoCount, 3);
      expect(sheet.fieldCount, 3);
      expect(
        sheet.rooms.every((r) => r.photos.every((p) => !p.storagePath.contains('expert'))),
        isTrue,
      );
    });

    test('ملاحظة الصورة بتفضل معاها', () {
      expect(sheet.rooms[0].photos.first.note, 'صورة رقم ١ هي الحيطة');
    });
  });

  group('الطلبات القديمة', () {
    test('مفيش صفوف أوض: بنقرا من حمولة الطلب', () {
      final sheet = buildShareSheet(
        requestId: 'abcdef12-3456-7890-abcd-ef1234567890',
        orderNumber: '',
        roomRows: const <Map<String, dynamic>>[],
        fieldRows: const <Map<String, dynamic>>[],
        photos: <RequestPhoto>[photo(id: 'p1', roomIndex: 0)],
        requestPayload: {
          'rooms': [
            {
              'name_ar': 'المطبخ',
              'notes': 'الحوض على الشباك',
              'place_ready': 'under_construction',
              'fields': {
                'wall_length': {
                  'label': 'طول الحائط',
                  'value_cm': 320,
                  'source': 'measured',
                },
              },
            },
          ],
        },
      );
      expect(sheet.rooms.length, 1);
      expect(sheet.rooms.first.name, 'المطبخ');
      expect(sheet.rooms.first.notes, 'الحوض على الشباك');
      expect(sheet.rooms.first.placeReady, 'تحت الإنشاء');
      expect(sheet.rooms.first.fields.first.valueLabel, '320 سم · مقيس');
      // رقم الطلب بيتحسب من المعرّف لو الطلب مالوش رقم.
      expect(sheet.orderNumber, 'ABCDEF');
    });

    test('مفيش أوض خالص: سطر واحد باسم القسم ومقاسات الطلب', () {
      final sheet = buildShareSheet(
        requestId: 'abcdef12-3456-7890-abcd-ef1234567890',
        orderNumber: 'ORD-7',
        roomRows: const <Map<String, dynamic>>[],
        fieldRows: <Map<String, dynamic>>[
          {
            'room_id': null,
            'field_key': 'width',
            'label_ar': 'العرض',
            'value_cm': 90,
            'source': 'estimated',
            'sort': 0,
          },
        ],
        photos: <RequestPhoto>[photo(id: 'p1', roomIndex: 0)],
        requestPayload: {
          'categories': {'name_ar': 'أخرى'},
        },
      );
      expect(sheet.rooms.length, 1);
      expect(sheet.rooms.first.name, 'أخرى');
      expect(sheet.rooms.first.fields.first.label, 'العرض');
      expect(sheet.rooms.first.photos.length, 1);
    });
  });
}
