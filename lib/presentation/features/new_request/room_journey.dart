// حالة رحلة الطلب: رقم الطلب والأوضة اللي عليها الشغل.
// الاختيار والإجابات الحقيقية محفوظين في الطلب نفسه (requests.rooms)؛
// اللي هنا بس القراءة والتحويل لصف أوضة.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/request_repository.dart';
import '../../../core/error_log.dart';
import '../../../core/formatters.dart';

/// أوضة اختارها العميل. ترتيبها في اللستة هو ترتيب مشيها في الرحلة.
class PickedRoom {
  const PickedRoom({
    required this.roomKey,
    required this.categoryId,
    required this.nameAr,
  });

  /// مفتاح الأوضة الثابت: bedroom، dressing، kitchen … الأوضتين ليهم نفس
  /// القسم في الداتابيز، فالمفتاح هو اللي بيفرّق بينهم.
  final String roomKey;
  final String categoryId;
  final String nameAr;
}

/// الطلب اللي الرحلة شغالة عليه، والأوض المختارة دلوقتي.
class FullFurnishingState {
  const FullFurnishingState({
    this.requestId,
    this.picked = const <PickedRoom>[],
  });

  final String? requestId;
  final List<PickedRoom> picked;
}

/// أوض الطلب المحفوظ، بالترتيب اللي العميل اختارها بيه.
/// بترجع لستة فاضية لو الطلب لسه ما اتحفظش، مش null.
List<Map<String, dynamic>> roomsOf(Map<String, dynamic>? request) {
  final raw = request?['rooms'];
  if (raw is! List) return <Map<String, dynamic>>[];
  return <Map<String, dynamic>>[
    for (final row in raw)
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

/// أوضة جديدة بحقولها الفاضية. الشاشات بتملاها بعدين.
Map<String, dynamic> emptyRoom(PickedRoom room) => <String, dynamic>{
      'room_key': room.roomKey,
      'category_id': room.categoryId,
      'name_ar': room.nameAr,
      'notes': '',
      'fields': <String, dynamic>{},
      'needs': <String>[],
      'photo_ids': <String>[],
    };

/// بيبني لستة الأوض اللي هتتحفظ، من غير ما يضيع شغل اتعمل قبل كده:
/// أي أوضة ليها نفس المفتاح بتاخد إجاباتها القديمة زي ما هي.
List<Map<String, dynamic>> roomsFor(
  List<PickedRoom> picked,
  List<Map<String, dynamic>> previous,
) {
  final byKey = <String, Map<String, dynamic>>{
    for (final row in previous)
      if (row['room_key'] is String) row['room_key'] as String: row,
  };
  return <Map<String, dynamic>>[
    for (final room in picked)
      byKey[room.roomKey] != null
          ? Map<String, dynamic>.from(byKey[room.roomKey]!)
          : emptyRoom(room),
  ];
}

/// الرجوع من أول شاشة في الرحلة: بيرجع لو فيه حاجة تحته، وإلا للرئيسية.
/// لو راوت الرئيسية عندك مش '/', غيّره هنا وبس.
void goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  context.go('/home');
}
