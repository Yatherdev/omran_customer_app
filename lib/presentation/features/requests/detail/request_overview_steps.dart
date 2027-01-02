import '../../../../core/enums.dart';
import '../../../../l10n/app_localizations.dart';

/// منطق «خط الرحلة» في صفحة الطلب: حساب المرحلة الحالية من حالة الطلب
/// أو من خطوات الـjourney، وتلميح المراجعة تحت اسم المرحلة.
/// منفصل عن الودجت عشان يفضل نقي ويتختبر لوحده.

int fallbackOverviewStep(Map<String, dynamic> request) {
  final raw = request['status'];
  final status = raw is String
      ? RequestStatus.values.firstWhere(
          (e) => e.dbValue == raw,
          orElse: () => RequestStatus.draft,
        )
      : RequestStatus.draft;
  switch (status) {
    case RequestStatus.draft:
    case RequestStatus.submitted:
    case RequestStatus.cancelled:
    case RequestStatus.rejected:
      return 1;
    case RequestStatus.inReview:
    case RequestStatus.awaitingCustomer:
      return 2;
    case RequestStatus.verificationRequested:
    case RequestStatus.quoted:
    case RequestStatus.negotiating:
      return 3;
    case RequestStatus.awaitingContract:
    case RequestStatus.contracted:
    case RequestStatus.inProduction:
    case RequestStatus.readyForDelivery:
    case RequestStatus.delivered:
    case RequestStatus.closed:
      return 4;
  }
}

({int count, int current}) overviewStepState(
  Map<String, dynamic> request,
  Map<String, dynamic>? journey,
) {
  final steps = journey?['steps'];
  if (steps is! List || steps.isEmpty) {
    return (count: 4, current: fallbackOverviewStep(request));
  }
  bool hasDate(int i) {
    if (i >= steps.length || steps[i] is! Map) return false;
    return (steps[i] as Map)['date'] != null;
  }

  final count = hasDate(3) ? 6 : 4;
  var current = count;
  for (var i = 0; i < count; i++) {
    if (!hasDate(i)) {
      current = i + 1;
      break;
    }
  }
  return (count: count, current: current);
}

/// تلميح قصير تحت اسم المرحلة في الخط — مش نص الملاحظة.
/// الملاحظة نفسها بتتقرا في شاشة المراجعة، مش هنا.
String? overviewReviewHint(
  Map<String, dynamic>? data,
  AppLocalizations l10n,
) {
  if (data == null) return null;
  final changes = data['changes'] as List? ?? const [];
  for (final c in changes) {
    if (c is Map && c['state'] == 'pending') {
      return null;
    }
  }
  final review = data['review'];
  if (review is Map) {
    final notes = review['notes'] as List? ?? const [];
    if (notes.isNotEmpty && notes.first is Map) {
      final body = (notes.first as Map)['body'];
      if (body is String && body.trim().isNotEmpty) return l10n.needsClarification;
    }
  }
  return null;
}
