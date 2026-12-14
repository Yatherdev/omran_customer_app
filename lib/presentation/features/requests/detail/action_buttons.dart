import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/quote_repository.dart';
import '../../../theme/spacing.dart';
import '../../../widgets/buttons.dart';
import 'detail_data.dart';

/// عدد الصور اللي عليها تعليقات من الفريق — الزرار يظهر بس لو فيه تعليقات.
final _annotatedPhotoCountProvider =
    FutureProvider.family<int, String>((ref, requestId) async {
  final rows =
      await ref.watch(quoteRepositoryProvider).fetchAnnotatedPhotos(requestId);
  return rows.length;
});

/// Context actions on the request detail: quote doc, contract, expert
/// notes, chat, delivery - shown only when the matching object exists.
/// Production/payments/visits/changes live in the order journey screens.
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
      if (const [
        'awaiting_customer',
        'quoted',
        'negotiating',
        'verification_requested',
      ].contains(status))
        AppButton(
          label: 'مراجعة الفريق',
          onPressed: () => context.push('/order/$requestId/review'),
        ),
      if ((ref.watch(_annotatedPhotoCountProvider(requestId)).valueOrNull ?? 0) >
          0)
        AppButton(
          label: 'ملاحظات الخبير',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/request/$requestId/notes'),
        ),
      if (extras.hasQuote && extras.quoteVersionId != null)
        AppButton(
          label: 'عرض السعر',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/quote/${extras.quoteVersionId}'),
        ),
      if (extras.contractStatus != null)
        AppButton(
          label: 'العقد',
          style: AppButtonStyle.outline,
          onPressed: () => context.push('/order/$requestId/contract'),
        ),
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
