import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/request_repository.dart';
import '../../../theme/colors.dart';
import '../../../widgets/overlays.dart';
import '../requests_screen.dart' show myRequestsProvider;
import 'detail_data.dart';

/// Cancellation is allowed only before the contract is signed
/// (draft … awaiting_contract) and for rejected requests.
bool canCancelRequest(String status) => const {
      'draft',
      'submitted',
      'in_review',
      'awaiting_customer',
      'quoted',
      'negotiating',
      'verification_requested',
      'awaiting_contract',
      'rejected',
    }.contains(status);

class CancelRequestButton extends ConsumerWidget {
  const CancelRequestButton({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _confirm(context, ref),
        icon: const Icon(Icons.cancel_outlined, size: 18),
        label: const Text('إلغاء الطلب'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: const Text('هل أنت متأكد من إلغاء هذا الطلب؟ لا يمكن التراجع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إلغاء الطلب',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(requestRepositoryProvider).cancelRequest(requestId);
      ref.invalidate(requestDetailProvider(requestId));
      ref.invalidate(requestExtrasProvider(requestId));
      ref.invalidate(myRequestsProvider);
      if (context.mounted) {
        showAppToast(context, 'تم إلغاء الطلب');
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, 'تعذر إلغاء الطلب');
      }
    }
  }
}
