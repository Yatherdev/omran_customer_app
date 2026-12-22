// بيانات التنفيذ: نفس الاستدعاء اللي شاشة «التنفيذ والتسليم» بتستخدمه،
// وصفحة المرحلة بتقرا منه، فالمرحلتين بيشوفوا نفس الحقيقة.
import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../data/realtime_db_tick.dart';

final orderStagesProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
      ref.watch(realtimeDbTickProvider);
      return ref.watch(journeyRepositoryProvider).stages(id);
    });

/// لينكات موقّعة لصور مرحلة واحدة.
///
/// المفتاح هو (الطلب، المرحلة) مش قايمة الصور نفسها: القايمة بتتعاد بناؤها
/// مع كل build، فلو كانت هي المفتاح العائلة كانت هتفضل تعيد التحميل للأبد.
final stagePhotoUrlsProvider = FutureProvider.autoDispose
    .family<List<String>, (String, String)>((ref, args) async {
      ref.watch(realtimeDbTickProvider);
      final payload = await ref.watch(orderStagesProvider(args.$1).future);
      final stage = buildStages(
        payload,
      ).where((s) => s.key == args.$2).firstOrNull;
      if (stage == null || !stage.hasPhotos) return const <String>[];
      final catalog = ref.watch(catalogRepositoryProvider);
      final out = <String>[];
      for (final p in stage.photos) {
        final path = p['path'] as String?;
        if (path == null || path.isEmpty) continue;
        try {
          out.add(await catalog.signedUrl('order-stage-photos', path));
        } catch (e) {
          logError('production_data.stagePhotoUrlsProvider', e);
        }
      }
      return out;
    });

/// بيرسم صورة المرحلة من اللينك الموقّع. التستات بتستبدله بصور من الذاكرة،
/// والشاشة الحقيقية بتستخدم الشبكة.
typedef StageImageBuilder = Widget Function(String url);

final stageImageBuilderProvider = Provider<StageImageBuilder>((ref) {
  return (url) => Image.network(
    url,
    fit: BoxFit.cover,
    width: double.infinity,
    errorBuilder: (_, __, ___) => Container(
      color: AppColors.cardTop,
      alignment: Alignment.center,
      child: const Icon(Icons.image_not_supported_outlined, size: 32),
    ),
    // مكان ثابت بدل سبينر بيلف: الصورة بتظهر أول ما تجهز، والشكل بيفضل هادي.
    loadingBuilder: (_, child, progress) => progress == null
        ? child
        : Container(
            color: AppColors.cardTop,
            alignment: Alignment.center,
            child: const Icon(Icons.image_outlined, size: 32),
          ),
  );
});

/// المراحل اللي العميل بيشوفها بالترتيب. in_workshop و assembly مخفيين
/// من get_order_stages للعميل أصلاً.
const visibleStageKeys = ['manufacturing', 'finishing', 'handover'];

const stageTitlesAr = {
  'manufacturing': 'التصنيع',
  'finishing': 'التشطيب',
  'handover': 'التسليم',
};

/// حالة المرحلة من ناحية العميل.
enum StageState { done, current, next, skipped }

/// مرحلة واحدة جاهزة للعرض: حالتها، تواريخها، ملاحظة الورشة، وصورها.
class ProductionStage {
  const ProductionStage({
    required this.key,
    required this.title,
    required this.state,
    this.happenedOn,
    this.expectedOn,
    this.delayReason,
    this.note,
    this.photos = const <Map<String, dynamic>>[],
  });

  final String key;
  final String title;
  final StageState state;

  /// اليوم اللي الورشة سجلت فيه المرحلة.
  final String? happenedOn;

  /// اليوم المتوقع للمرحلة، لو الورشة كتبته.
  final String? expectedOn;

  /// سبب التأخير اللي الورشة كتبته، لو فيه تأخير.
  final String? delayReason;
  final String? note;

  /// صور المرحلة زي ما هي في الداتابيز (فيها path).
  final List<Map<String, dynamic>> photos;

  bool get hasPhotos => photos.isNotEmpty;

  /// كل حاجة اتسجلت على المرحلة خلصت أو شغالة — بتفتح صفحة فيها صورها.
  bool get isOpenable => state != StageState.next;

  String get stateAr => switch (state) {
    StageState.done => 'خلصت',
    StageState.current => 'شغالة دلوقتي',
    StageState.next => 'لسه ما بدأتش',
    StageState.skipped => 'اتخطّت',
  };
}

/// بيبني المراحل التلاتة من رد `get_order_stages`.
///
/// الورشة بتسجل أي مرحلة مش بالترتيب، فآخر مرحلة متسجلة هي اللي شغالة
/// دلوقتي، واللي قبلها متسجلة = خلصت، واللي قبلها من غير سجل = اتخطّت.
List<ProductionStage> buildStages(
  Map<String, dynamic> data, {
  bool allDone = false,
}) {
  final records = (data['records'] as List? ?? const [])
      .whereType<Map<dynamic, dynamic>>()
      .toList();
  final byKey = <String, Map<dynamic, dynamic>>{
    for (final r in records)
      if (r['stage_key'] is String) r['stage_key'] as String: r,
  };
  final lastRecorded = visibleStageKeys.lastIndexWhere(
    (key) => byKey[key] != null,
  );

  return [
    for (var i = 0; i < visibleStageKeys.length; i++)
      () {
        final key = visibleStageKeys[i];
        final record = byKey[key];
        final StageState state;
        if (allDone && record != null) {
          state = StageState.done;
        } else if (record != null && i == lastRecorded) {
          state = StageState.current;
        } else if (record != null) {
          state = StageState.done;
        } else if (i < lastRecorded) {
          state = StageState.skipped;
        } else {
          state = StageState.next;
        }
        final photos = (record?['photos'] as List? ?? const [])
            .whereType<Map<dynamic, dynamic>>()
            .map((p) => Map<String, dynamic>.from(p))
            .toList();
        return ProductionStage(
          key: key,
          title: stageTitlesAr[key] ?? key,
          state: state,
          happenedOn: record?['happened_on'] as String?,
          expectedOn: record?['expected_on'] as String?,
          delayReason: (record?['delay_reason'] as String?)?.trim(),
          note: (record?['note'] as String?)?.trim(),
          photos: photos,
        );
      }(),
  ];
}

/// المرحلة الجاية بعد الحالية، أو null لو كل حاجة متسجلة.
ProductionStage? nextStageOf(List<ProductionStage> stages) {
  for (final s in stages) {
    if (s.state == StageState.next) return s;
  }
  return null;
}

/// المرحلة الحالية (اللي شغالة دلوقتي)، أو آخر مرحلة لو الطلب خلص.
ProductionStage? currentStageOf(List<ProductionStage> stages) {
  for (final s in stages) {
    if (s.state == StageState.current) return s;
  }
  return stages.isEmpty ? null : stages.last;
}
