// بيانات التنفيذ: نفس الاستدعاء اللي شاشة «التنفيذ والتسليم» بتستخدمه،
// وصفحة المرحلة بتقرا منه، فالمرحلتين بيشوفوا نفس الحقيقة.
import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/json_num.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/journey_repository.dart';
import '../../../data/realtime_db_tick.dart';

final orderStagesProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) {
            ref.watch(realtimeTickProvider(DbTickKind.orders));
      ref.watch(realtimeTickProvider(DbTickKind.money));
      return ref.watch(journeyRepositoryProvider).stages(id);
    });

/// لينكات موقّعة لصور مرحلة واحدة.
///
/// المفتاح هو (الطلب، المرحلة) مش قايمة الصور نفسها: القايمة بتتعاد بناؤها
/// مع كل build، فلو كانت هي المفتاح العائلة كانت هتفضل تعيد التحميل للأبد.
final stagePhotoUrlsProvider = FutureProvider.autoDispose
    .family<List<String>, (String, String)>((ref, args) async {
            ref.watch(realtimeTickProvider(DbTickKind.orders));
      ref.watch(realtimeTickProvider(DbTickKind.money));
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

/// أسماء المراحل بلغة العميل. العربي هو نفسه stageTitlesAr.
String stageTitleFor(AppLocalizations l10n, String key) => switch (key) {
  'manufacturing' => l10n.stageTitleManufacturing,
  'finishing' => l10n.stageTitleFinishing,
  'handover' => l10n.stageTitleHandover,
  _ => stageTitlesAr[key] ?? key,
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

  /// حالة المرحلة بلغة العميل. العربي زي ما هو بالحرف.
  String stateLabel(AppLocalizations l10n) => switch (state) {
    StageState.done => l10n.stageDone,
    StageState.current => l10n.stageCurrent,
    StageState.next => l10n.stageNext,
    StageState.skipped => l10n.stageSkipped,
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

/// أقل نسبة تظهر على الشريط في أول يوم، عشان التنفيذ يبان إنه بدأ.
const double kMinProductionProgress = 0.02;

/// حساب المدة والعدّاد — برّه الرسم، عشان الشاشة تفضل عرض بس.
class ProductionSummary {
  const ProductionSummary({
    required this.isDone,
    required this.readyForDelivery,
    required this.deliveryDate,
    required this.dayNumber,
    required this.totalDays,
    required this.remainingDays,
    required this.progress,
    required this.progressValue,
    required this.progressNote,
    required this.engineerMeta,
  });

  factory ProductionSummary.from({
    required Map<String, dynamic> data,
    required bool isDone,
    required bool readyForDelivery,
    required String deliveredOn,
    required AppLocalizations l10n,
  }) {
    final f = AppFormats.of(l10n.localeName);
    final leadDays = asInt(data['lead_days'], 0);
    final elapsedDays = asInt(data['elapsed_days'], 0);
    final deliveryDate = f.date(data['delivery_date'] as String?);
    final engineer = (data['engineer_name'] as String? ?? '').trim();
    final engineerHours = asIntOrNull(data['engineer_hours']);

    // أول يوم هو «يوم ١» مش «يوم ٠».
    final dayNumber = elapsedDays < 0 ? 1 : elapsedDays + 1;
    // «يوم ١ من ٣٠» معناها إن يوم واحد عدّى، فالفاضل ٢٩.
    final remainingDays = leadDays > 0
        ? (leadDays - dayNumber).clamp(0, leadDays)
        : 0;

    final String progressValue;
    final String? progressNote;
    if (isDone) {
      progressValue = deliveredOn.isEmpty
          ? l10n.prodDelivered
          : l10n.prodDeliveredOn(deliveredOn);
      progressNote = null;
    } else if (leadDays > 0) {
      progressValue =
          l10n.prodDayOf(f.digits(dayNumber), f.digits(leadDays));
      final left = remainingDays == 0
          ? l10n.prodPeriodOver
          : l10n.prodDaysLeft(f.digits(remainingDays));
      progressNote = deliveryDate.isEmpty
          ? left
          : '$left · ${l10n.prodExpectedDelivery(deliveryDate)}';
    } else {
      progressValue = elapsedDays > 0
          ? l10n.prodDaysElapsed(f.digits(elapsedDays))
          : l10n.prodNotStarted;
      progressNote = deliveryDate.isEmpty
          ? null
          : l10n.prodExpectedDelivery(deliveryDate);
    }

    // الشريط بيعكس الأيام اللي عدت، وأول يوم بيبان فيه إن التنفيذ بدأ.
    var dayProgress = leadDays > 0
        ? (elapsedDays / leadDays).clamp(0.0, 1.0)
        : 0.0;
    if (leadDays > 0 && dayProgress <= 0) {
      dayProgress = (1 / leadDays).clamp(kMinProductionProgress, 1.0);
    }

    final metaParts = <String>[
      if (engineer.isNotEmpty) l10n.prodEngineer(engineer),
      if (engineer.isNotEmpty && engineerHours != null && engineerHours > 0)
        l10n.prodEngineerHours(f.digits(engineerHours)),
    ];

    return ProductionSummary(
      isDone: isDone,
      readyForDelivery: readyForDelivery,
      deliveryDate: deliveryDate,
      dayNumber: dayNumber,
      totalDays: leadDays,
      remainingDays: remainingDays,
      progress: dayProgress,
      progressValue: progressValue,
      progressNote: progressNote,
      engineerMeta: metaParts.isEmpty ? null : metaParts.join(' · '),
    );
  }

  final bool isDone;
  final bool readyForDelivery;
  final String deliveryDate;
  final int dayNumber;
  final int totalDays;
  final num remainingDays;
  final double progress;
  final String progressValue;
  final String? progressNote;
  final String? engineerMeta;

  /// «٢٩ يوم» — كارد «فاضل». null للطلب المتسلّم أو من غير مدة.
  String? daysLeftLabel(AppLocalizations l10n) => isDone || totalDays <= 0
      ? null
      : l10n.prodDaysElapsed(
          AppFormats.of(l10n.localeName).digits(remainingDays),
        );
}

