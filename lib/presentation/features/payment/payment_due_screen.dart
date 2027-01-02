// دفعات الطلب — الحالة الحية لكل دفعة.
//
// الدفعات مش أرقام في العرض: لما الطلب يوصل التصنيع بتظهر دفعة التصنيع،
// ولما يبقى جاهز للتسليم بتظهر دفعة التسليم. الاستحقاق نفسه جاي من الداتابيز
// (`due_now`)، والشاشة بتعرض وبتنفّذ بس.
import 'package:flutter/material.dart';
import '../../../widgets/design_kit.dart';
import '../../../widgets/surface_card.dart';
import '../../../widgets/app_loading_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../core/payment_names.dart';
import '../../../widgets/app_feedback.dart';
import '../../../data/journey_repository.dart';
import '../journey/journey_shared.dart';
import 'payment_data.dart';
import 'payment_record_tile.dart';
import 'workshop_visit_dialog.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';
import '../../../core/json_num.dart';
import '../../../../l10n/app_localizations.dart';
import '../new_request/room_localization.dart' show localizedRoomNameFromArabic;
import '../../../core/app_failure.dart';

part 'payment_due_logic.dart';
part 'payment_due_cards.dart';
part 'payment_due_rows.dart';

/// مقاسات صفحة الدفعات.
const double _kSummaryRingSize = 168;
const num _kPercentScale = 100;

class PaymentDueScreen extends ConsumerWidget {
  const PaymentDueScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(orderPaymentsProvider(requestId));
    final journeyAsync = ref.watch(orderJourneyProvider(requestId));
    final refunds =
        ref.watch(requestRefundsProvider(requestId)).valueOrNull ??
        const <OrderRefundRow>[];
    final proofs =
        ref.watch(paymentProofsProvider(requestId)).valueOrNull ??
        const <String, List<PaymentProofRow>>{};
    final orderNumber =
        ref.watch(orderNumberProvider(requestId)).valueOrNull ?? '';
    return Scaffold(
      backgroundColor: AppColors.canvasTop,
      // نفس هيدر صفحات الطلب: العنوان على اليمين والكود في شيب على الشمال.
      appBar: JourneyAppBar(
        title: l10n.financialStatus,
        reference: orderNumber.isEmpty ? null : orderNumber,
        background: AppColors.canvasTop,
      ),
      body: WarmBackdrop(
        child: AppRefresh(
          onRefresh: () =>
              refreshAll(ref, <ProviderOrFamily>[myDuePaymentsProvider]),
          child: async.when(
            loading: () => const AppLoadingBar(),
            error: (e, __) => AppErrorState(
              failure: failureFrom(e, operation: 'load_payments'),
              title: l10n.loadPaymentsError,
              onRetry: () => ref.invalidate(orderPaymentsProvider(requestId)),
            ),
            data: (rows) => _body(
              context,
              ref,
              rows,
              refunds,
              proofs,
              Map<String, dynamic>.from(
                (journeyAsync.valueOrNull?['cost'] as Map?) ?? const {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    List<OrderPaymentRow> rows,
    List<OrderRefundRow> refunds,
    Map<String, List<PaymentProofRow>> proofs,
    Map<String, dynamic> costMap,
  ) {
    final sections = _PaymentSections.from(rows);
    final cost = _CostBreakdown.from(costMap);
    void uploadFor(OrderPaymentRow row) =>
        context.push('/pay/$requestId/proof?payment=${row.id}');

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s16,
        28,
      ),
      children: [
        _MoneySummaryCard(cost: cost),
        if (sections.dueNow != null || sections.upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _UpcomingCard(
            dueNow: sections.dueNow,
            upcoming: sections.upcoming,
            proofs: proofs,
            onUpload: uploadFor,
          ),
        ],
        if (sections.recorded.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          _RecordedCard(recorded: sections.recorded, proofs: proofs),
        ],
        if (rows.isEmpty) const _NoPaymentsNote(),
        const SizedBox(height: AppSpace.s16),
        const _ProtectedPaymentsLine(),
        if (refunds.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          _RefundsSection(refunds: refunds),
        ],
      ],
    );
  }
}
