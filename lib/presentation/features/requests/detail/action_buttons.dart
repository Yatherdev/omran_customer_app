import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../theme/spacing.dart';
import '../../../widgets/buttons.dart';
import 'detail_data.dart';

/// Context actions on the request detail: quote, contract, expert notes,
/// chat - shown only when the matching object exists.
class RequestActionButtons extends ConsumerWidget {
  const RequestActionButtons({
    super.key,
    required this.requestId,
    required this.status,
  });

  final String requestId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final extras = ref.watch(requestExtrasProvider(requestId)).valueOrNull;
    if (extras == null) return const SizedBox.shrink();

    final children = <Widget>[
      if (extras.conversationId != null)
        AppButton(
          label: 'راسل الخبير',
          style: AppButtonStyle.outline,
          onPressed: () =>
              context.push('/chat/${extras.conversationId}'),
        ),
      if (status == 'awaiting_customer')
        AppButton(
          label: 'ملاحظات الخبير',
          onPressed: () => context.push('/request/$requestId/notes'),
        ),
      if (extras.hasQuote && extras.quoteVersionId != null)
        AppButton(
          label: 'عرض السعر',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/quote/${extras.quoteVersionId}'),
        ),
      if (extras.contractStatus == 'sent' ||
          extras.contractStatus == 'approved_electronically' ||
          extras.contractStatus == 'signed_in_person')
        AppButton(
          label: 'العقد',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/request/$requestId/contract'),
        ),
      if (extras.contractStatus == 'sent' ||
          extras.contractStatus == 'approved_electronically' ||
          extras.contractStatus == 'signed_in_person' ||
          status == 'contracted' ||
          status == 'in_production' ||
          status == 'ready_for_delivery' ||
          status == 'delivered') ...[
        if (status == 'contracted' ||
            status == 'in_production' ||
            status == 'ready_for_delivery' ||
            status == 'delivered') ...[
          AppButton(
            label: 'الدفعات',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/payments'),
          ),
          AppButton(
            label: 'حجز موعد',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/book'),
          ),
          AppButton(
            label: 'طلب تغيير',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/change'),
          ),
          AppButton(
            label: 'بدائل الخامات',
            style: AppButtonStyle.outline,
            onPressed: () => context.push('/request/$requestId/alternatives'),
          ),
        ],
        if (status == 'in_production' || status == 'ready_for_delivery') ...[
          AppButton(
            label: 'متابعة التصنيع',
            onPressed: () => context.push('/request/$requestId/production'),
          ),
        ],
        if (status == 'delivered') ...[
          AppButton(
            label: 'الاستلام والضمان',
            onPressed: () => context.push('/request/$requestId/delivery'),
          ),
          AppButton(
            label: 'شكوى أو صيانة',
            style: AppButtonStyle.outline,
            onPressed: () => context.push(
              '/account/complaint?kind=صيانة&request=$requestId',
            ),
          ),
        ],
      ],
    ];

    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.x2),
          children[i],
        ],
      ],
    );
  }
}
